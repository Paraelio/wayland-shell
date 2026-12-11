package main

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

const managedHeader = "# Managed by Paraelio Shell. Unrelated settings are preserved."
const managedName = "99-paraelio-shell.conf"

type ConfigFile struct {
	Path string
	Text string
}

type Effective struct {
	Current        string `json:"current"`
	ThemeDir       string `json:"themeDir"`
	CurrentSource  string `json:"currentSource"`
	ThemeDirSource string `json:"themeDirSource"`
}

type ConflictSource struct {
	Path  string `json:"path"`
	Value string `json:"value"`
}

type Conflict struct {
	Key            string           `json:"key"`
	Path           string           `json:"path,omitempty"`
	Value          string           `json:"value,omitempty"`
	Expected       string           `json:"expected,omitempty"`
	ManagedValue   string           `json:"managedValue,omitempty"`
	EffectiveValue string           `json:"effectiveValue,omitempty"`
	Winner         string           `json:"winner,omitempty"`
	Overrides      []ConflictSource `json:"overrides,omitempty"`
}

type StatusInfo struct {
	Version         string     `json:"version"`
	Privileged      bool       `json:"privileged"`
	SddmInstalled   bool       `json:"sddmInstalled"`
	HelperInstalled bool       `json:"helperInstalled"`
	SystemThemeDir  string     `json:"systemThemeDir"`
	ManagedConfig   string     `json:"managedConfig"`
	ManagedPresent  bool       `json:"managedPresent"`
	Effective       Effective  `json:"effective"`
	Conflicts       []Conflict `json:"conflicts"`
}

func readConfigFiles(paths Paths) ([]ConfigFile, error) {
	files := []ConfigFile{}

	for _, dir := range []string{paths.VendorConfigDir, paths.ConfigDir} {
		entries, err := os.ReadDir(dir)
		if err != nil {
			if errors.Is(err, os.ErrNotExist) {
				continue
			}
			return nil, fail("config_read", "cannot read the SDDM configuration directory "+dir, exitIO)
		}
		// os.ReadDir returns entries sorted by filename; that is the order SDDM
		// uses within a configuration directory.
		for _, entry := range entries {
			if entry.IsDir() || !strings.HasSuffix(entry.Name(), ".conf") {
				continue
			}
			pathValue := filepath.Join(dir, entry.Name())
			file, err := readConfigFile(pathValue)
			if err != nil {
				return nil, err
			}
			files = append(files, file)
		}
	}

	if _, err := os.Lstat(paths.LegacyConfig); err == nil {
		file, err := readConfigFile(paths.LegacyConfig)
		if err != nil {
			return nil, err
		}
		files = append(files, file)
	} else if !errors.Is(err, os.ErrNotExist) {
		return nil, fail("config_read", "cannot inspect "+paths.LegacyConfig, exitIO)
	}

	return files, nil
}

func readConfigFile(pathValue string) (ConfigFile, error) {
	info, err := os.Stat(pathValue)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return ConfigFile{}, fail("config_read", "configuration file disappeared: "+pathValue, exitIO)
		}
		return ConfigFile{}, fail("config_read", "cannot inspect "+pathValue, exitIO)
	}
	if !info.Mode().IsRegular() {
		return ConfigFile{}, fail("config_read", "not a regular file: "+pathValue, exitIO)
	}
	if info.Size() > maxConfigFileSize {
		return ConfigFile{}, fail("config_too_large", "configuration file is too large: "+pathValue, exitValidation)
	}
	data, err := os.ReadFile(pathValue)
	if err != nil {
		return ConfigFile{}, fail("config_read", "cannot read "+pathValue, exitIO)
	}
	return ConfigFile{Path: pathValue, Text: string(data)}, nil
}

func parseIni(text string) map[string]map[string]string {
	sections := map[string]map[string]string{"": {}}
	group := ""
	text = strings.TrimPrefix(text, "\ufeff")
	for _, rawLine := range strings.Split(strings.ReplaceAll(text, "\r\n", "\n"), "\n") {
		line := strings.TrimSpace(rawLine)
		if line == "" || strings.HasPrefix(line, "#") || strings.HasPrefix(line, ";") {
			continue
		}
		if strings.HasPrefix(line, "[") && strings.HasSuffix(line, "]") {
			group = strings.TrimSpace(line[1 : len(line)-1])
			if _, ok := sections[group]; !ok {
				sections[group] = map[string]string{}
			}
			continue
		}
		index := strings.IndexByte(line, '=')
		if index <= 0 {
			continue
		}
		key := strings.TrimSpace(line[:index])
		if key == "" {
			continue
		}
		if _, ok := sections[group]; !ok {
			sections[group] = map[string]string{}
		}
		sections[group][key] = strings.TrimSpace(line[index+1:])
	}
	return sections
}

func themeValues(text string) map[string]string {
	return parseIni(text)["Theme"]
}

func effectiveConfig(files []ConfigFile) Effective {
	result := Effective{}
	for _, file := range files {
		section := themeValues(file.Text)
		if value, ok := section["Current"]; ok {
			result.Current = value
			result.CurrentSource = file.Path
		}
		if value, ok := section["ThemeDir"]; ok {
			result.ThemeDir = value
			result.ThemeDirSource = file.Path
		}
	}
	return result
}

func isAfterManaged(pathValue, managedPath string) bool {
	cleaned := filepath.Clean(pathValue)
	managed := filepath.Clean(managedPath)
	if cleaned == managed {
		return false
	}
	legacyConfig := filepath.Join(filepath.Dir(filepath.Dir(managed)), "sddm.conf")
	if cleaned == legacyConfig {
		return true
	}
	configDir := filepath.Dir(managed)
	if filepath.Dir(cleaned) == configDir {
		return filepath.Base(cleaned) > filepath.Base(managed)
	}
	return false
}

func blockingConflicts(files []ConfigFile, desiredCurrent, desiredThemeDir, managedPath string) []Conflict {
	conflicts := []Conflict{}
	for _, file := range files {
		if !isAfterManaged(file.Path, managedPath) {
			continue
		}
		section := themeValues(file.Text)
		if value, ok := section["Current"]; ok && value != desiredCurrent {
			conflicts = append(conflicts, Conflict{
				Key:      "Current",
				Path:     file.Path,
				Value:    value,
				Expected: desiredCurrent,
			})
		}
		if value, ok := section["ThemeDir"]; ok && value != desiredThemeDir {
			conflicts = append(conflicts, Conflict{
				Key:      "ThemeDir",
				Path:     file.Path,
				Value:    value,
				Expected: desiredThemeDir,
			})
		}
	}
	return conflicts
}

func analyzeConflicts(files []ConfigFile, managedPath string) []Conflict {
	var managedText string
	found := false
	for _, file := range files {
		if file.Path == managedPath {
			managedText = file.Text
			found = true
			break
		}
	}
	if !found {
		return []Conflict{}
	}
	managed := themeValues(managedText)
	effective := effectiveConfig(files)
	out := []Conflict{}
	for _, key := range []string{"Current", "ThemeDir"} {
		managedValue, ok := managed[key]
		if !ok {
			continue
		}
		source := effective.CurrentSource
		value := effective.Current
		if key == "ThemeDir" {
			source = effective.ThemeDirSource
			value = effective.ThemeDir
		}
		if source == managedPath {
			continue
		}
		overrides := []ConflictSource{}
		for _, file := range files {
			if !isAfterManaged(file.Path, managedPath) {
				continue
			}
			section := themeValues(file.Text)
			if other, exists := section[key]; exists && other != managedValue {
				overrides = append(overrides, ConflictSource{Path: file.Path, Value: other})
			}
		}
		out = append(out, Conflict{
			Key:            key,
			ManagedValue:   managedValue,
			EffectiveValue: value,
			Winner:         source,
			Overrides:      overrides,
		})
	}
	return out
}

type iniUpdate struct {
	Key   string
	Value string
}

func updateIni(text, sectionName string, updates []iniUpdate) string {
	source := strings.ReplaceAll(strings.ReplaceAll(text, "\r\n", "\n"), "\r", "\n")
	lines := strings.Split(source, "\n")
	if len(lines) > 0 && lines[len(lines)-1] == "" {
		lines = lines[:len(lines)-1]
	}

	start := -1
	for index, line := range lines {
		trimmed := strings.TrimSpace(line)
		if strings.HasPrefix(trimmed, "[") && strings.HasSuffix(trimmed, "]") {
			if strings.TrimSpace(trimmed[1:len(trimmed)-1]) == sectionName {
				start = index
				break
			}
		}
	}

	if start < 0 {
		if len(lines) > 0 && strings.TrimSpace(lines[len(lines)-1]) != "" {
			lines = append(lines, "")
		}
		lines = append(lines, "["+sectionName+"]")
		for _, update := range updates {
			lines = append(lines, update.Key+"="+update.Value)
		}
		return strings.TrimRight(strings.Join(lines, "\n"), "\n") + "\n"
	}

	end := len(lines)
	for index := start + 1; index < len(lines); index++ {
		trimmed := strings.TrimSpace(lines[index])
		if strings.HasPrefix(trimmed, "[") && strings.HasSuffix(trimmed, "]") {
			end = index
			break
		}
	}

	wanted := map[string]bool{}
	for _, update := range updates {
		wanted[update.Key] = true
	}
	seen := map[string]bool{}
	out := make([]string, 0, len(lines)+len(updates))
	for index, line := range lines {
		if index > start && index < end {
			trimmed := strings.TrimSpace(line)
			isComment := strings.HasPrefix(trimmed, "#") || strings.HasPrefix(trimmed, ";")
			if !isComment {
				if equals := strings.IndexByte(line, '='); equals > 0 {
					key := strings.TrimSpace(line[:equals])
					if wanted[key] {
						if !seen[key] {
							for _, update := range updates {
								if update.Key == key {
									out = append(out, key+"="+update.Value)
									seen[key] = true
									break
								}
							}
						}
						continue
					}
				}
			}
		}
		out = append(out, line)
	}

	missing := []iniUpdate{}
	for _, update := range updates {
		if !seen[update.Key] {
			missing = append(missing, update)
		}
	}
	if len(missing) > 0 {
		insertAt := start + 1
		for scan := start + 1; scan < len(out); scan++ {
			trimmed := strings.TrimSpace(out[scan])
			if strings.HasPrefix(trimmed, "[") && strings.HasSuffix(trimmed, "]") {
				break
			}
			if trimmed != "" {
				insertAt = scan + 1
			}
		}
		additions := make([]string, 0, len(missing))
		for _, update := range missing {
			additions = append(additions, update.Key+"="+update.Value)
		}
		out = append(out[:insertAt], append(additions, out[insertAt:]...)...)
	}

	return strings.TrimRight(strings.Join(out, "\n"), "\n") + "\n"
}

func buildManagedConfig(existing, themeID, themeDir string) string {
	if strings.TrimSpace(existing) == "" {
		return managedHeader + "\n[Theme]\nCurrent=" + themeID + "\nThemeDir=" + themeDir + "\n"
	}
	return updateIni(existing, "Theme", []iniUpdate{
		{Key: "Current", Value: themeID},
		{Key: "ThemeDir", Value: themeDir},
	})
}

func writeManagedConfig(paths Paths, themeID, themeDir string) ([]string, error) {
	warnings := []string{}
	if err := requireDirectoryNoSymlink(paths.ConfigDir); err != nil {
		return warnings, err
	}

	existing := ""
	if info, err := os.Lstat(paths.ManagedConfig); err == nil {
		if info.Mode()&os.ModeSymlink != 0 {
			return warnings, fail("unsafe_symlink", "refusing to replace a symbolic link at "+paths.ManagedConfig, exitValidation)
		}
		if !info.Mode().IsRegular() {
			return warnings, fail("invalid_path", "the managed configuration is not a regular file", exitValidation)
		}
		text, readErr := readRegularFile(paths.ManagedConfig, maxConfigFileSize)
		if readErr != nil {
			return warnings, readErr
		}
		existing = text
	} else if !errors.Is(err, os.ErrNotExist) {
		return warnings, fail("io_error", "cannot inspect "+paths.ManagedConfig, exitIO)
	}

	content := buildManagedConfig(existing, themeID, themeDir)
	temp, err := os.CreateTemp(paths.ConfigDir, ".paraelio-sddm-*.tmp")
	if err != nil {
		return warnings, fail("io_error", "cannot create a temporary configuration file", exitIO)
	}
	tempPath := temp.Name()
	cleanup := func() {
		temp.Close()
		os.Remove(tempPath)
	}
	if err := temp.Chmod(0o644); err != nil {
		cleanup()
		return warnings, fail("io_error", "cannot set permissions on the temporary file", exitIO)
	}
	if err := chownRoot(tempPath); err != nil {
		cleanup()
		return warnings, err
	}
	if _, err := temp.WriteString(content); err != nil {
		cleanup()
		return warnings, fail("io_error", "cannot write the temporary configuration file", exitIO)
	}
	if err := temp.Sync(); err != nil {
		cleanup()
		return warnings, fail("io_error", "cannot sync the temporary configuration file", exitIO)
	}
	if err := temp.Close(); err != nil {
		os.Remove(tempPath)
		return warnings, fail("io_error", "cannot close the temporary configuration file", exitIO)
	}
	if err := os.Rename(tempPath, paths.ManagedConfig); err != nil {
		os.Remove(tempPath)
		return warnings, fail("io_error", "cannot install the managed configuration", exitIO)
	}
	if err := chownRoot(paths.ManagedConfig); err != nil {
		return warnings, err
	}
	syncDir(paths.ConfigDir)
	return warnings, nil
}

func verifyEffective(paths Paths, themeID, themeDir string) (Effective, []Conflict, []string, error) {
	warnings := []string{}
	files, err := readConfigFiles(paths)
	if err != nil {
		return Effective{}, nil, warnings, err
	}
	effective := effectiveConfig(files)
	conflicts := analyzeConflicts(files, paths.ManagedConfig)
	if effective.Current != themeID || effective.ThemeDir != themeDir {
		details := []string{
			"Current=" + effective.Current + " from " + displaySource(effective.CurrentSource),
			"ThemeDir=" + effective.ThemeDir + " from " + displaySource(effective.ThemeDirSource),
		}
		if len(conflicts) > 0 {
			for _, conflict := range conflicts {
				details = append(details, fmt.Sprintf("%s: %s overrides %s", conflict.Key, conflict.EffectiveValue, conflict.ManagedValue))
				for _, override := range conflict.Overrides {
					details = append(details, "  "+override.Path+" -> "+override.Value)
				}
			}
		}
		helperErr := fail("conflict",
			"another SDDM configuration file overrides the theme written by Paraelio Shell",
			exitConflict, details...)
		return effective, conflicts, warnings, helperErr
	}
	if effective.CurrentSource != paths.ManagedConfig {
		warnings = append(warnings, "Another SDDM configuration file repeats the same Current value with higher precedence.")
	}
	if effective.ThemeDirSource != paths.ManagedConfig && effective.ThemeDir != "" {
		warnings = append(warnings, "Another SDDM configuration file repeats the same ThemeDir value with higher precedence.")
	}
	return effective, conflicts, warnings, nil
}

func displaySource(source string) string {
	if source == "" {
		return "an unset value"
	}
	return source
}

func buildStatus(paths Paths, euid int) (*StatusInfo, error) {
	files, err := readConfigFiles(paths)
	if err != nil {
		return nil, err
	}
	effective := effectiveConfig(files)
	managedPresent := false
	for _, file := range files {
		if file.Path == paths.ManagedConfig {
			managedPresent = true
			break
		}
	}
	sddmInstalled := false
	if info, statErr := os.Stat(paths.SystemThemeDir); statErr == nil && info.IsDir() {
		sddmInstalled = true
	}
	for _, binary := range paths.SddmBinaries {
		if binary == "" {
			continue
		}
		if info, lookErr := os.Stat(binary); lookErr == nil && info.Mode().IsRegular() {
			sddmInstalled = true
			break
		}
	}
	helperInstalled := false
	if info, statErr := os.Stat(paths.HelperPath); statErr == nil && info.Mode().IsRegular() {
		helperInstalled = true
	}
	return &StatusInfo{
		Version:         version,
		Privileged:      euid == 0,
		SddmInstalled:   sddmInstalled,
		HelperInstalled: helperInstalled,
		SystemThemeDir:  paths.SystemThemeDir,
		ManagedConfig:   paths.ManagedConfig,
		ManagedPresent:  managedPresent,
		Effective:       effective,
		Conflicts:       analyzeConflicts(files, paths.ManagedConfig),
	}, nil
}
