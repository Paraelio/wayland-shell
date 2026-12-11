package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func stubPackageOwnership(t *testing.T, owned, known bool) {
	t.Helper()
	previous := packageOwnership
	packageOwnership = func(string) (bool, bool) { return owned, known }
	t.Cleanup(func() { packageOwnership = previous })
}

func TestValidateThemeDir(t *testing.T) {
	root := t.TempDir()
	themeDir := filepath.Join(root, "amadeus")
	makeTestTheme(t, themeDir)
	theme, err := validateThemeDir(root, themeDir)
	if err != nil {
		t.Fatalf("validateThemeDir: %v", err)
	}
	if !theme.Valid || theme.Name != "Test Theme" || theme.Author != "Tester" {
		t.Fatalf("unexpected theme: %#v", theme)
	}
	if theme.MainScript != "Main.qml" || theme.ConfigFile != "theme.conf" {
		t.Fatalf("unexpected files: %#v", theme)
	}
}

func TestValidateThemeWithoutMetadata(t *testing.T) {
	root := t.TempDir()
	themeDir := filepath.Join(root, "plain")
	writeTestFile(t, filepath.Join(themeDir, "Main.qml"), "import QtQuick\nItem {}\n")
	theme, err := validateThemeDir(root, themeDir)
	if err != nil {
		t.Fatalf("validateThemeDir: %v", err)
	}
	if !theme.Valid || theme.HasMetadata {
		t.Fatalf("unexpected theme: %#v", theme)
	}
	if theme.Name != "plain" {
		t.Fatalf("Name = %q", theme.Name)
	}
	found := false
	for _, warning := range theme.Warnings {
		if strings.Contains(warning, "metadata.desktop is missing") {
			found = true
		}
	}
	if !found {
		t.Fatalf("missing metadata warning: %#v", theme.Warnings)
	}
}

func TestValidateThemeRejectsMissingMainScript(t *testing.T) {
	root := t.TempDir()
	themeDir := filepath.Join(root, "broken")
	writeTestFile(t, filepath.Join(themeDir, "metadata.desktop"), "[Sddm]\nName=Broken\n")
	_, err := validateThemeDir(root, themeDir)
	if err == nil {
		t.Fatal("expected an error")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "missing_main_script" {
		t.Fatalf("unexpected error: %#v", err)
	}
}

func TestValidateThemeRejectsSymlinkedMainScript(t *testing.T) {
	root := t.TempDir()
	themeDir := filepath.Join(root, "linked")
	writeTestFile(t, filepath.Join(root, "outside.qml"), "import QtQuick\nItem {}\n")
	if err := os.MkdirAll(themeDir, 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.Symlink(filepath.Join(root, "outside.qml"), filepath.Join(themeDir, "Main.qml")); err != nil {
		t.Skipf("symlinks are unavailable: %v", err)
	}
	_, err := validateThemeDir(root, themeDir)
	if err == nil {
		t.Fatal("expected a symlink error")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "unsafe_symlink" {
		t.Fatalf("unexpected error: %#v", err)
	}
}

func TestInstallAndRemoveTheme(t *testing.T) {
	stubPackageOwnership(t, false, true)
	paths := testPaths(t)
	sourceRoot := t.TempDir()
	source := filepath.Join(sourceRoot, "mytheme")
	makeTestTheme(t, source)

	theme, installed, warnings, err := installTheme(paths, source)
	if err != nil {
		t.Fatalf("installTheme: %v", err)
	}
	if theme.ID != "mytheme" || installed != filepath.Join(paths.SystemThemeDir, "mytheme") {
		t.Fatalf("unexpected install result: %#v %q", theme, installed)
	}
	if !strings.Contains(strings.Join(warnings, " "), "record") && len(warnings) > 0 {
		t.Logf("warnings: %#v", warnings)
	}
	if _, err := os.Stat(filepath.Join(installed, "Main.qml")); err != nil {
		t.Fatalf("installed Main.qml: %v", err)
	}
	recorded, err := manifestHas(paths, "mytheme")
	if err != nil || !recorded {
		t.Fatalf("manifestHas = %v, %v", recorded, err)
	}

	removed, _, err := removeTheme(paths, "mytheme")
	if err != nil {
		t.Fatalf("removeTheme: %v", err)
	}
	if removed != installed {
		t.Fatalf("removed = %q", removed)
	}
	if _, err := os.Stat(installed); !os.IsNotExist(err) {
		t.Fatalf("theme still exists: %v", err)
	}
	recorded, err = manifestHas(paths, "mytheme")
	if err != nil || recorded {
		t.Fatalf("manifestHas after removal = %v, %v", recorded, err)
	}
}

func TestInstallRejectsSymlinkedSource(t *testing.T) {
	paths := testPaths(t)
	root := t.TempDir()
	real := filepath.Join(root, "real")
	makeTestTheme(t, real)
	link := filepath.Join(root, "linked")
	if err := os.Symlink(real, link); err != nil {
		t.Skipf("symlinks are unavailable: %v", err)
	}
	_, _, _, err := installTheme(paths, link)
	if err == nil {
		t.Fatal("expected an error")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "unsafe_symlink" {
		t.Fatalf("unexpected error: %#v", err)
	}
}

func TestInstallRejectsSymlinkedSourceParent(t *testing.T) {
	paths := testPaths(t)
	root := t.TempDir()
	real := filepath.Join(root, "real")
	makeTestTheme(t, filepath.Join(real, "mytheme"))
	link := filepath.Join(root, "linked")
	if err := os.Symlink(real, link); err != nil {
		t.Skipf("symlinks are unavailable: %v", err)
	}
	_, _, _, err := installTheme(paths, filepath.Join(link, "mytheme"))
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "unsafe_symlink" {
		t.Fatalf("expected unsafe_symlink, got %v", err)
	}
	if _, err := os.Stat(filepath.Join(paths.SystemThemeDir, "mytheme")); !os.IsNotExist(err) {
		t.Fatalf("install must leave no destination: %v", err)
	}
}

func TestInstallRejectsSymlinkInsideTheme(t *testing.T) {
	stubPackageOwnership(t, false, true)
	paths := testPaths(t)
	root := t.TempDir()
	source := filepath.Join(root, "mytheme")
	makeTestTheme(t, source)
	if err := os.Symlink("/etc/passwd", filepath.Join(source, "leak")); err != nil {
		t.Skipf("symlinks are unavailable: %v", err)
	}
	_, _, _, err := installTheme(paths, source)
	if err == nil {
		t.Fatal("expected an error")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "unsafe_symlink" {
		t.Fatalf("unexpected error: %#v", err)
	}
	if _, err := os.Stat(filepath.Join(paths.SystemThemeDir, "mytheme")); !os.IsNotExist(err) {
		t.Fatalf("a partial theme was left behind: %v", err)
	}
}

func TestInstallRejectsTraversalAndInvalidIdentifiers(t *testing.T) {
	paths := testPaths(t)
	for _, source := range []string{"relative/theme", "/tmp/../tmp/theme"} {
		if _, _, _, err := installTheme(paths, source); err == nil {
			t.Fatalf("installTheme(%q) succeeded", source)
		}
	}
	if _, _, _, err := applyTheme(paths, "../theme", 1000); err == nil {
		t.Fatal("applyTheme accepted a traversal identifier")
	}
}

func TestApplyWritesManagedConfiguration(t *testing.T) {
	stubPackageOwnership(t, false, true)
	paths := testPaths(t)
	themeDir := filepath.Join(paths.SystemThemeDir, "amadeus")
	makeTestTheme(t, themeDir)

	theme, effective, warnings, err := applyTheme(paths, "amadeus", 1000)
	if err != nil {
		t.Fatalf("applyTheme: %v (%#v)", err, warnings)
	}
	if theme.ID != "amadeus" || effective.Current != "amadeus" {
		t.Fatalf("unexpected result: %#v %#v", theme, effective)
	}
	data, err := os.ReadFile(paths.ManagedConfig)
	if err != nil {
		t.Fatalf("managed config: %v", err)
	}
	if !strings.Contains(string(data), "Current=amadeus") {
		t.Fatalf("managed config:\n%s", data)
	}
}

func TestApplyRefusesAHigherPrecedenceConflict(t *testing.T) {
	stubPackageOwnership(t, false, true)
	paths := testPaths(t)
	themeDir := filepath.Join(paths.SystemThemeDir, "amadeus")
	makeTestTheme(t, themeDir)
	writeTestFile(t, filepath.Join(paths.ConfigDir, "zz-local.conf"), "[Theme]\nCurrent=local\n")

	_, _, _, err := applyTheme(paths, "amadeus", 1000)
	if err == nil {
		t.Fatal("expected a conflict")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "conflict" {
		t.Fatalf("unexpected error: %#v", err)
	}
	if _, statErr := os.Stat(paths.ManagedConfig); !os.IsNotExist(statErr) {
		t.Fatalf("the managed configuration was written despite the conflict: %v", statErr)
	}
}

func TestApplyInstallsAPersonalThemeFirst(t *testing.T) {
	stubPackageOwnership(t, false, true)
	paths := testPaths(t)
	personal := t.TempDir()
	paths.PersonalThemeDirs = []string{personal}
	source := filepath.Join(personal, "mine")
	makeTestTheme(t, source)

	theme, effective, warnings, err := applyTheme(paths, "mine", 1000)
	if err != nil {
		t.Fatalf("applyTheme: %v (%#v)", err, warnings)
	}
	if theme.ID != "mine" || effective.Current != "mine" {
		t.Fatalf("unexpected result: %#v %#v", theme, effective)
	}
	if _, err := os.Stat(filepath.Join(paths.SystemThemeDir, "mine", "Main.qml")); err != nil {
		t.Fatalf("personal theme was not installed: %v", err)
	}
	found := false
	for _, warning := range warnings {
		if strings.Contains(warning, "copy of the personal theme") {
			found = true
		}
	}
	if !found {
		t.Fatalf("missing personal-copy warning: %#v", warnings)
	}
}

func TestRemoveActiveThemeIsRefused(t *testing.T) {
	stubPackageOwnership(t, false, true)
	paths := testPaths(t)
	themeDir := filepath.Join(paths.SystemThemeDir, "amadeus")
	makeTestTheme(t, themeDir)
	if _, err := writeManagedConfig(paths, "amadeus", paths.SystemThemeDir); err != nil {
		t.Fatalf("writeManagedConfig: %v", err)
	}
	_, _, err := removeTheme(paths, "amadeus")
	if err == nil {
		t.Fatal("expected an active-theme error")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "active_theme" {
		t.Fatalf("unexpected error: %#v", err)
	}
}

func TestRemovePackageOwnedThemeIsRefused(t *testing.T) {
	stubPackageOwnership(t, true, true)
	paths := testPaths(t)
	themeDir := filepath.Join(paths.SystemThemeDir, "breeze")
	makeTestTheme(t, themeDir)
	_, _, err := removeTheme(paths, "breeze")
	// breeze is the implicit default and is protected before the package check.
	if err == nil {
		t.Fatal("expected an error")
	}
	helperErr, ok := err.(*helperError)
	if !ok || (helperErr.Code != "active_theme" && helperErr.Code != "package_owned") {
		t.Fatalf("unexpected error: %#v", err)
	}

	themeDir = filepath.Join(paths.SystemThemeDir, "vendor-theme")
	makeTestTheme(t, themeDir)
	_, _, err = removeTheme(paths, "vendor-theme")
	if err == nil {
		t.Fatal("expected a package-owned error")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "package_owned" {
		t.Fatalf("unexpected error: %#v", err)
	}
}

func TestRemoveUnknownOwnershipRequiresTheManifest(t *testing.T) {
	stubPackageOwnership(t, false, false)
	paths := testPaths(t)
	themeDir := filepath.Join(paths.SystemThemeDir, "manual")
	makeTestTheme(t, themeDir)

	_, _, err := removeTheme(paths, "manual")
	if err == nil {
		t.Fatal("expected a package_unknown error")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "package_unknown" {
		t.Fatalf("unexpected error: %#v", err)
	}

	if err := recordInstall(paths, "manual", themeDir); err != nil {
		t.Fatalf("recordInstall: %v", err)
	}
	if _, _, err := removeTheme(paths, "manual"); err != nil {
		t.Fatalf("removeTheme after recording: %v", err)
	}
}

func TestRequestingUIDUsesPkexecIdentity(t *testing.T) {
	t.Setenv("PKEXEC_UID", "1000")
	t.Setenv("SUDO_UID", "1001")
	if got := requestingUID(); got != 1000 {
		t.Fatalf("requestingUID = %d, want 1000", got)
	}
	t.Setenv("PKEXEC_UID", "")
	if got := requestingUID(); got != 1001 {
		t.Fatalf("requestingUID fallback = %d, want 1001", got)
	}
	t.Setenv("SUDO_UID", "")
	t.Setenv("PKEXEC_UID", "not-a-number")
	if got := requestingUID(); got != os.Geteuid() {
		t.Fatalf("requestingUID fallback = %d, want euid", got)
	}
}
