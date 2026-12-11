package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"os/user"
	"path/filepath"
	"strconv"
	"strings"
	"time"
)

type ThemeInfo struct {
	ID          string   `json:"id"`
	Path        string   `json:"path"`
	Source      string   `json:"source,omitempty"`
	Name        string   `json:"name"`
	Description string   `json:"description,omitempty"`
	Author      string   `json:"author,omitempty"`
	Version     string   `json:"version,omitempty"`
	DeclaredID  string   `json:"declaredId,omitempty"`
	MainScript  string   `json:"mainScript"`
	ConfigFile  string   `json:"configFile,omitempty"`
	Screenshot  string   `json:"screenshot,omitempty"`
	QtVersion   string   `json:"qtVersion,omitempty"`
	HasMetadata bool     `json:"hasMetadata"`
	Valid       bool     `json:"valid"`
	Warnings    []string `json:"warnings,omitempty"`
}

func unescapeDesktopValue(value string) string {
	replacer := strings.NewReplacer(
		`\\`, `\`,
		`\s`, " ",
		`\n`, "\n",
		`\t`, "\t",
		`\r`, "\r",
	)
	return replacer.Replace(value)
}

func metadataValues(text string) (map[string]string, bool) {
	sections := parseIni(text)
	values := map[string]string{}
	for _, group := range []string{"", "Sddm", "SddmGreeterTheme"} {
		for key, value := range sections[group] {
			values[key] = unescapeDesktopValue(value)
		}
	}
	present := false
	for _, group := range []string{"", "Sddm", "SddmGreeterTheme"} {
		if len(sections[group]) > 0 {
			present = true
		}
	}
	// A group header alone still counts as metadata for parity with the QML
	// parser, even when it declares no keys.
	if !present && (strings.Contains(text, "[Sddm") || strings.Contains(text, "[Desktop Entry]")) {
		present = true
	}
	return values, present
}

func metadataFromTheme(themeDir string) (map[string]string, bool, []string, error) {
	warnings := []string{}
	metaPath := filepath.Join(themeDir, "metadata.desktop")
	info, err := os.Lstat(metaPath)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return map[string]string{}, false, warnings, nil
		}
		return nil, false, warnings, fail("io_error", "cannot inspect metadata.desktop", exitIO)
	}
	if info.Mode()&os.ModeSymlink != 0 {
		warnings = append(warnings, "metadata.desktop is a symbolic link and was ignored.")
		return map[string]string{}, false, warnings, nil
	}
	if !info.Mode().IsRegular() {
		warnings = append(warnings, "metadata.desktop is not a regular file and was ignored.")
		return map[string]string{}, false, warnings, nil
	}
	text, err := readRegularFile(metaPath, maxConfigFileSize)
	if err != nil {
		return nil, false, warnings, err
	}
	values, present := metadataValues(text)
	return values, present, warnings, nil
}

func validateThemeFile(base, relative string) error {
	clean, ok := validRelPath(relative)
	if !ok {
		return fail("invalid_path", "unsafe relative path in theme metadata", exitValidation, relative)
	}
	target := filepath.Join(base, filepath.FromSlash(clean))
	info, err := lstat(target)
	if err != nil {
		return err
	}
	if info.Mode()&os.ModeSymlink != 0 {
		return fail("unsafe_symlink", "theme file is a symbolic link", exitValidation, clean)
	}
	if !info.Mode().IsRegular() {
		return fail("invalid_path", "theme file is not a regular file", exitValidation, clean)
	}
	if err := resolvedInside(base, target); err != nil {
		return err
	}
	file, err := openNoFollow(target)
	if err != nil {
		return err
	}
	return file.Close()
}

// validateThemeDir returns a theme even when it is not applicable: `Valid`
// reflects whether the main QML script exists and is readable. Missing
// ConfigFile or Screenshot files are warnings only.
func validateThemeDir(base, themeDir string) (*ThemeInfo, error) {
	info, err := checkDirectoryNoSymlink(themeDir)
	if err != nil {
		return nil, err
	}
	_ = info
	if err := resolvedInside(base, themeDir); err != nil {
		return nil, err
	}
	id := filepath.Base(themeDir)
	if !validThemeID(id) {
		return nil, fail("invalid_id", "the theme directory name is not a valid identifier", exitValidation, id)
	}

	values, hasMetadata, warnings, err := metadataFromTheme(themeDir)
	if err != nil {
		return nil, err
	}
	if !hasMetadata {
		warnings = append(warnings, "metadata.desktop is missing; the directory name is used.")
	} else if values["Name"] == "" {
		warnings = append(warnings, "metadata.desktop does not define Name; the directory name is used.")
	}
	if values["Theme-Id"] != "" && values["Theme-Id"] != id {
		warnings = append(warnings, fmt.Sprintf("Theme-Id %q differs from the directory name %q.", values["Theme-Id"], id))
	}

	mainScript := "Main.qml"
	if values["MainScript"] != "" {
		mainScript = values["MainScript"]
	}
	mainClean, ok := validRelPath(mainScript)
	if !ok {
		return nil, fail("invalid_path", "MainScript is not a safe relative path", exitValidation, mainScript)
	}
	if err := validateThemeFile(themeDir, mainClean); err != nil {
		if helperErr, ok := err.(*helperError); ok && helperErr.Code == "not_found" {
			return nil, fail("missing_main_script", "the theme QML entry point is missing", exitValidation, mainClean)
		}
		return nil, err
	}

	configFile := ""
	if values["ConfigFile"] != "" {
		if clean, valid := validRelPath(values["ConfigFile"]); valid {
			configFile = clean
		} else {
			warnings = append(warnings, "ConfigFile is not a safe relative path and was ignored.")
		}
	}
	if configFile != "" {
		if err := validateThemeFile(themeDir, configFile); err != nil {
			warnings = append(warnings, "The declared ConfigFile is missing or unsafe; it was not validated.")
		}
	}

	screenshot := ""
	if values["Screenshot"] != "" {
		if clean, valid := validRelPath(values["Screenshot"]); valid {
			screenshot = clean
		} else {
			warnings = append(warnings, "Screenshot is not a safe relative path and was ignored.")
		}
	}
	if screenshot != "" {
		if err := validateThemeFile(themeDir, screenshot); err != nil {
			warnings = append(warnings, "The declared Screenshot is missing or unsafe; a conventional preview will be used.")
			screenshot = ""
		}
	}

	name := values["Name"]
	if name == "" {
		name = id
	}
	return &ThemeInfo{
		ID:          id,
		Path:        themeDir,
		Source:      "system",
		Name:        name,
		Description: values["Description"],
		Author:      values["Author"],
		Version:     values["Version"],
		DeclaredID:  values["Theme-Id"],
		MainScript:  mainClean,
		ConfigFile:  configFile,
		Screenshot:  screenshot,
		QtVersion:   values["QtVersion"],
		HasMetadata: hasMetadata,
		Valid:       true,
		Warnings:    warnings,
	}, nil
}

// requestingUID returns the identity that pkexec authenticated. The helper runs
// with euid 0, so euid cannot be used to find the invoking user's themes.
func requestingUID() int {
	for _, name := range []string{"PKEXEC_UID", "SUDO_UID"} {
		value := strings.TrimSpace(os.Getenv(name))
		if value == "" {
			continue
		}
		if uid, err := strconv.Atoi(value); err == nil && uid > 0 {
			return uid
		}
	}
	return os.Geteuid()
}

func personalThemeDirs(paths Paths, uid int) ([]string, error) {
	if len(paths.PersonalThemeDirs) > 0 {
		return append([]string(nil), paths.PersonalThemeDirs...), nil
	}
	account, err := user.LookupId(strconv.Itoa(uid))
	if err != nil {
		return nil, fail("user_lookup", "cannot resolve the requesting user", exitValidation)
	}
	if account.HomeDir == "" {
		return nil, fail("user_lookup", "the requesting user has no home directory", exitValidation)
	}
	return []string{
		filepath.Join(account.HomeDir, ".local/share/sddm/themes"),
		filepath.Join(account.HomeDir, ".themes/sddm"),
	}, nil
}

func findPersonalTheme(paths Paths, id string, uid int) (string, error) {
	dirs, err := personalThemeDirs(paths, uid)
	if err != nil {
		return "", err
	}
	for _, dir := range dirs {
		candidate := filepath.Join(dir, id)
		info, statErr := os.Lstat(candidate)
		if statErr != nil {
			if errors.Is(statErr, os.ErrNotExist) {
				continue
			}
			continue
		}
		if info.Mode()&os.ModeSymlink != 0 {
			return "", fail("unsafe_symlink", "the personal theme directory is a symbolic link", exitValidation, candidate)
		}
		if info.IsDir() {
			return candidate, nil
		}
	}
	return "", nil
}

func applyTheme(paths Paths, id string, uid int) (*ThemeInfo, *Effective, []string, error) {
	if !validThemeID(id) {
		return nil, nil, nil, fail("invalid_id", "invalid theme identifier", exitValidation, id)
	}
	if err := requireDirectoryNoSymlink(paths.SystemThemeDir); err != nil {
		return nil, nil, nil, err
	}
	requestedDir := filepath.Clean(paths.SystemThemeDir)
	themePath := filepath.Join(requestedDir, id)
	warnings := []string{}

	info, err := os.Lstat(themePath)
	if err != nil {
		if !errors.Is(err, os.ErrNotExist) {
			return nil, nil, nil, fail("io_error", "cannot inspect the system theme", exitIO)
		}
		personalPath, personalErr := findPersonalTheme(paths, id, uid)
		if personalErr != nil {
			return nil, nil, nil, personalErr
		}
		if personalPath == "" {
			return nil, nil, nil, fail("not_found", "theme not found", exitNotFound, id)
		}
		_, installed, installWarnings, installErr := installTheme(paths, personalPath)
		if installErr != nil {
			return nil, nil, nil, installErr
		}
		themePath = installed
		warnings = append(warnings, installWarnings...)
		warnings = append(warnings, "A copy of the personal theme was installed in the system theme directory.")
	} else {
		if info.Mode()&os.ModeSymlink != 0 {
			return nil, nil, nil, fail("unsafe_symlink", "the active theme path is a symbolic link", exitValidation)
		}
		if !info.IsDir() {
			return nil, nil, nil, fail("invalid_path", "the theme path is not a directory", exitValidation)
		}
	}

	theme, err := validateThemeDir(requestedDir, themePath)
	if err != nil {
		return nil, nil, nil, err
	}
	theme.Source = "system"
	if !theme.Valid {
		return nil, nil, nil, fail("invalid_theme", "the theme is not applicable", exitValidation, theme.Warnings...)
	}

	files, err := readConfigFiles(paths)
	if err != nil {
		return nil, nil, nil, err
	}
	if conflicts := blockingConflicts(files, id, requestedDir, paths.ManagedConfig); len(conflicts) > 0 {
		details := []string{}
		for _, conflict := range conflicts {
			details = append(details, fmt.Sprintf("%s: %s sets %q (expected %q)", conflict.Path, conflict.Key, conflict.Value, conflict.Expected))
		}
		return nil, nil, nil, fail("conflict",
			"another SDDM configuration file has higher precedence; resolve it before applying a theme",
			exitConflict, details...)
	}

	writeWarnings, err := writeManagedConfig(paths, id, requestedDir)
	if err != nil {
		return nil, nil, nil, err
	}
	warnings = append(warnings, writeWarnings...)

	effective, conflicts, verifyWarnings, err := verifyEffective(paths, id, requestedDir)
	warnings = append(warnings, verifyWarnings...)
	if err != nil {
		// Never report success when another file wins. The managed file has
		// already been written, but the caller gets the conflict and the
		// offending paths.
		details := errorDetails(err)
		for _, conflict := range conflicts {
			details = append(details, fmt.Sprintf("%s: managed %q, effective %q", conflict.Key, conflict.ManagedValue, conflict.EffectiveValue))
		}
		message := "another SDDM configuration file overrides the theme written by Paraelio Shell"
		if helperErr, ok := err.(*helperError); ok {
			message = helperErr.Message
		}
		return theme, &effective, warnings, fail("conflict", message, exitConflict, details...)
	}
	if effective.Current != id || effective.ThemeDir != requestedDir {
		return theme, &effective, warnings, fail("conflict", "the applied theme did not become effective", exitConflict)
	}
	return theme, &effective, warnings, nil
}

func errorDetails(err error) []string {
	if helperErr, ok := err.(*helperError); ok {
		return append([]string(nil), helperErr.Details...)
	}
	return nil
}

func bestEffortThemeInfo(themeDir string) *ThemeInfo {
	values, _, _, err := metadataFromTheme(themeDir)
	if err != nil {
		return nil
	}
	main := values["MainScript"]
	if main == "" {
		main = "Main.qml"
	}
	clean, ok := validRelPath(main)
	if !ok {
		return nil
	}
	return &ThemeInfo{MainScript: clean}
}

func installTheme(paths Paths, source string) (*ThemeInfo, string, []string, error) {
	warnings := []string{}
	cleaned, err := normalizeAbsolutePath(source)
	if err != nil {
		return nil, "", warnings, err
	}
	sourceInfo, err := os.Lstat(cleaned)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return nil, "", warnings, fail("not_found", "source theme not found", exitNotFound)
		}
		return nil, "", warnings, fail("io_error", "cannot inspect the source theme", exitIO)
	}
	if sourceInfo.Mode()&os.ModeSymlink != 0 {
		return nil, "", warnings, fail("unsafe_symlink", "the source theme is a symbolic link", exitValidation)
	}
	if !sourceInfo.IsDir() {
		return nil, "", warnings, fail("invalid_path", "the source theme must be a directory", exitValidation)
	}

	id := filepath.Base(cleaned)
	if !validThemeID(id) {
		return nil, "", warnings, fail("invalid_id", "the source directory name is not a valid theme identifier", exitValidation, id)
	}

	if err := requireDirectoryNoSymlink(paths.SystemThemeDir); err != nil {
		return nil, "", warnings, err
	}
	destination := filepath.Join(paths.SystemThemeDir, id)
	if info, statErr := os.Lstat(destination); statErr == nil {
		_ = info
		owned, known := packageOwnership(destination)
		if known && owned {
			return nil, "", warnings, fail("package_owned", "the destination is owned by a system package", exitPackage, id)
		}
		return nil, "", warnings, fail("already_exists", "a system theme with this identifier already exists", exitValidation, destination)
	} else if !errors.Is(statErr, os.ErrNotExist) {
		return nil, "", warnings, fail("io_error", "cannot inspect the destination", exitIO)
	}

	// Validate the source before copying anything as root.
	sourceTheme, err := validateThemeDir(filepath.Dir(cleaned), cleaned)
	if err != nil {
		return nil, "", warnings, err
	}
	warnings = append(warnings, sourceTheme.Warnings...)

	temp, err := os.MkdirTemp(paths.SystemThemeDir, ".paraelio-"+id+"-")
	if err != nil {
		return nil, "", warnings, fail("io_error", "cannot create a temporary theme directory", exitIO)
	}
	cleanup := func() { os.RemoveAll(temp) }
	if err := os.Chmod(temp, 0o755); err != nil {
		cleanup()
		return nil, "", warnings, fail("io_error", "cannot set permissions on the temporary theme directory", exitIO)
	}
	if _, err := copyThemeTree(cleaned, temp); err != nil {
		cleanup()
		return nil, "", warnings, err
	}
	if err := chownRoot(temp); err != nil {
		cleanup()
		return nil, "", warnings, err
	}
	if err := os.Rename(temp, destination); err != nil {
		cleanup()
		return nil, "", warnings, fail("already_exists", "a system theme with this identifier already exists", exitValidation, destination)
	}
	syncDir(paths.SystemThemeDir)

	installedTheme, err := validateThemeDir(paths.SystemThemeDir, destination)
	if err != nil {
		return nil, destination, warnings, err
	}
	installedTheme.Warnings = append(installedTheme.Warnings, warnings...)
	if err := recordInstall(paths, id, cleaned); err != nil {
		return installedTheme, destination, append(warnings, "The theme was installed but could not be recorded in the helper manifest."), nil
	}
	return installedTheme, destination, installedTheme.Warnings, nil
}

func removeTheme(paths Paths, id string) (string, []string, error) {
	if !validThemeID(id) {
		return "", nil, fail("invalid_id", "invalid theme identifier", exitValidation, id)
	}
	if err := requireDirectoryNoSymlink(paths.SystemThemeDir); err != nil {
		return "", nil, err
	}
	destination := filepath.Join(paths.SystemThemeDir, id)

	files, err := readConfigFiles(paths)
	if err != nil {
		return "", nil, err
	}
	effective := effectiveConfig(files)
	if effective.Current == id || (effective.Current == "" && id == "breeze") {
		return "", nil, fail("active_theme", "the active theme cannot be removed", exitConflict, id)
	}

	info, err := os.Lstat(destination)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return "", nil, fail("not_found", "theme not found", exitNotFound, id)
		}
		return "", nil, fail("io_error", "cannot inspect the theme", exitIO)
	}
	if info.Mode()&os.ModeSymlink != 0 {
		return "", nil, fail("unsafe_symlink", "the theme directory is a symbolic link", exitValidation)
	}
	if !info.IsDir() {
		return "", nil, fail("invalid_path", "the theme path is not a directory", exitValidation)
	}
	if !isPathInside(paths.SystemThemeDir, destination) {
		return "", nil, fail("unsafe_path", "the theme path escapes the system theme directory", exitValidation)
	}

	var themeInfo *ThemeInfo
	if candidate, validateErr := validateThemeDir(paths.SystemThemeDir, destination); validateErr == nil {
		themeInfo = candidate
	} else {
		themeInfo = bestEffortThemeInfo(destination)
	}
	owned, known := themePackageOwnership(destination, themeInfo)
	if owned {
		return "", nil, fail("package_owned", "packages own this theme; remove it with the package manager", exitPackage, id)
	}
	if !known {
		recorded, manifestErr := manifestHas(paths, id)
		if manifestErr != nil {
			return "", nil, manifestErr
		}
		if !recorded {
			return "", nil, fail("package_unknown",
				"package ownership could not be determined for this theme; refusing to remove it",
				exitPackage, id)
		}
	}

	trashDir := filepath.Join(paths.StateDir, "trash")
	if err := requireDirectoryNoSymlink(paths.StateDir); err != nil {
		return "", nil, err
	}
	if err := os.MkdirAll(trashDir, 0o755); err != nil {
		return "", nil, fail("io_error", "cannot create the removal staging directory", exitIO)
	}
	if err := chownRoot(trashDir); err != nil {
		return "", nil, err
	}
	trashPath := filepath.Join(trashDir, id+"-"+strconv.FormatInt(time.Now().UnixNano(), 10))
	if err := os.Rename(destination, trashPath); err != nil {
		return "", nil, fail("io_error", "cannot stage the theme for removal", exitIO)
	}
	syncDir(paths.SystemThemeDir)
	warnings := []string{}
	if err := os.RemoveAll(trashPath); err != nil {
		warnings = append(warnings, "The theme was removed from the theme directory but its staged copy remains in "+trashPath+".")
	}
	if err := forgetInstall(paths, id); err != nil {
		warnings = append(warnings, "The theme was removed but the helper manifest could not be updated.")
	}
	return destination, warnings, nil
}

type manifestTheme struct {
	Source      string `json:"source"`
	InstalledAt string `json:"installedAt"`
}

type manifestDocument struct {
	Version int                      `json:"version"`
	Themes  map[string]manifestTheme `json:"themes"`
}

func manifestPath(paths Paths) string {
	return filepath.Join(paths.StateDir, "installed.json")
}

func loadManifest(paths Paths) (manifestDocument, []string, error) {
	document := manifestDocument{Version: 1, Themes: map[string]manifestTheme{}}
	warnings := []string{}
	text, err := readRegularFile(manifestPath(paths), 1<<20)
	if err != nil {
		if helperErr, ok := err.(*helperError); ok && helperErr.Code == "not_found" {
			return document, warnings, nil
		}
		if helperErr, ok := err.(*helperError); ok && helperErr.Code == "unsafe_symlink" {
			return document, append(warnings, "The helper manifest is a symbolic link and was ignored."), nil
		}
		return manifestDocument{Version: 1, Themes: map[string]manifestTheme{}}, nil, err
	}
	if strings.TrimSpace(text) == "" {
		return document, warnings, nil
	}
	if err := json.Unmarshal([]byte(text), &document); err != nil {
		return manifestDocument{Version: 1, Themes: map[string]manifestTheme{}}, append(warnings, "The helper manifest is invalid and was ignored."), nil
	}
	if document.Themes == nil {
		document.Themes = map[string]manifestTheme{}
	}
	return document, warnings, nil
}

func saveManifest(paths Paths, document manifestDocument) error {
	if err := requireDirectoryNoSymlink(paths.StateDir); err != nil {
		return err
	}
	data, err := json.MarshalIndent(document, "", "  ")
	if err != nil {
		return fail("encode_failed", "cannot encode the helper manifest", exitIO)
	}
	temp, err := os.CreateTemp(paths.StateDir, ".paraelio-manifest-*.tmp")
	if err != nil {
		return fail("io_error", "cannot create a temporary helper manifest", exitIO)
	}
	tempPath := temp.Name()
	cleanup := func() {
		temp.Close()
		os.Remove(tempPath)
	}
	if err := temp.Chmod(0o644); err != nil {
		cleanup()
		return fail("io_error", "cannot set permissions on the helper manifest", exitIO)
	}
	if err := chownRoot(tempPath); err != nil {
		cleanup()
		return err
	}
	if _, err := temp.Write(append(data, '\n')); err != nil {
		cleanup()
		return fail("io_error", "cannot write the helper manifest", exitIO)
	}
	if err := temp.Sync(); err != nil {
		cleanup()
		return fail("io_error", "cannot sync the helper manifest", exitIO)
	}
	if err := temp.Close(); err != nil {
		os.Remove(tempPath)
		return fail("io_error", "cannot close the helper manifest", exitIO)
	}
	if err := os.Rename(tempPath, manifestPath(paths)); err != nil {
		os.Remove(tempPath)
		return fail("io_error", "cannot install the helper manifest", exitIO)
	}
	syncDir(paths.StateDir)
	return nil
}

func recordInstall(paths Paths, id, source string) error {
	document, _, err := loadManifest(paths)
	if err != nil {
		return err
	}
	document.Version = 1
	document.Themes[id] = manifestTheme{Source: source, InstalledAt: time.Now().UTC().Format(time.RFC3339)}
	return saveManifest(paths, document)
}

func forgetInstall(paths Paths, id string) error {
	document, _, err := loadManifest(paths)
	if err != nil {
		return err
	}
	if _, ok := document.Themes[id]; !ok {
		return nil
	}
	delete(document.Themes, id)
	return saveManifest(paths, document)
}

func manifestHas(paths Paths, id string) (bool, error) {
	document, _, err := loadManifest(paths)
	if err != nil {
		return false, err
	}
	_, ok := document.Themes[id]
	return ok, nil
}
