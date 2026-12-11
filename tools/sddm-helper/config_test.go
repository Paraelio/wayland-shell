package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func writeTestFile(t *testing.T, pathValue, content string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(pathValue), 0o755); err != nil {
		t.Fatalf("mkdir %s: %v", filepath.Dir(pathValue), err)
	}
	if err := os.WriteFile(pathValue, []byte(content), 0o644); err != nil {
		t.Fatalf("write %s: %v", pathValue, err)
	}
}

func testPaths(t *testing.T) Paths {
	t.Helper()
	root := t.TempDir()
	return Paths{
		SystemThemeDir:  filepath.Join(root, "themes"),
		VendorConfigDir: filepath.Join(root, "vendor"),
		ConfigDir:       filepath.Join(root, "conf.d"),
		LegacyConfig:    filepath.Join(root, "sddm.conf"),
		ManagedConfig:   filepath.Join(root, "conf.d", managedName),
		StateDir:        filepath.Join(root, "state"),
		HelperPath:      filepath.Join(root, "paraelio-sddm-helper"),
		SddmBinaries:    []string{filepath.Join(root, "sddm")},
	}
}

func makeTestTheme(t *testing.T, dir string) {
	t.Helper()
	writeTestFile(t, filepath.Join(dir, "Main.qml"), "import QtQuick\nItem {}\n")
	writeTestFile(t, filepath.Join(dir, "theme.conf"), "[General]\n")
	writeTestFile(t, filepath.Join(dir, "preview.png"), "not-an-image")
	writeTestFile(t, filepath.Join(dir, "metadata.desktop"), `[SddmGreeterTheme]
Name=Test Theme
Author=Tester
Version=1.0
Theme-Id=`+filepath.Base(dir)+`
MainScript=Main.qml
ConfigFile=theme.conf
Screenshot=preview.png
QtVersion=6
`)
}

func TestUpdateIniPreservesUnrelatedSettings(t *testing.T) {
	existing := `# local comment
[General]
Numlock=on

[Theme]
Current=old
CursorTheme=breeze

[Users]
MaximumUid=60000
`
	updated := buildManagedConfig(existing, "amadeus", "/usr/share/sddm/themes")
	for _, expected := range []string{"# local comment", "Numlock=on", "CursorTheme=breeze", "MaximumUid=60000", "Current=amadeus", "ThemeDir=/usr/share/sddm/themes"} {
		if !strings.Contains(updated, expected) {
			t.Fatalf("updated configuration is missing %q:\n%s", expected, updated)
		}
	}
	if strings.Contains(updated, "Current=old") {
		t.Fatalf("old Current was not replaced:\n%s", updated)
	}
	if got := themeValues(updated)["Current"]; got != "amadeus" {
		t.Fatalf("Current = %q", got)
	}
}

func TestNewManagedConfiguration(t *testing.T) {
	created := buildManagedConfig("", "amadeus", "/usr/share/sddm/themes")
	expected := managedHeader + "\n[Theme]\nCurrent=amadeus\nThemeDir=/usr/share/sddm/themes\n"
	if created != expected {
		t.Fatalf("unexpected managed configuration:\n%s", created)
	}
}

func TestConfigPrecedenceAndSorting(t *testing.T) {
	paths := testPaths(t)
	writeTestFile(t, filepath.Join(paths.VendorConfigDir, "default.conf"), "[Theme]\nCurrent=breeze\nThemeDir=/vendor/themes\n")
	writeTestFile(t, filepath.Join(paths.ConfigDir, "20-middle.conf"), "[Theme]\nCurrent=amadeus\n")
	writeTestFile(t, filepath.Join(paths.ConfigDir, managedName), "[Theme]\nCurrent=astronaut\n")
	writeTestFile(t, paths.ConfigDir+"/10-first.conf", "[Theme]\nThemeDir=/first/themes\n")
	writeTestFile(t, paths.LegacyConfig, "[Theme]\nCurrent=final\n")

	files, err := readConfigFiles(paths)
	if err != nil {
		t.Fatalf("readConfigFiles: %v", err)
	}
	effective := effectiveConfig(files)
	if effective.Current != "final" {
		t.Fatalf("Current = %q, want final", effective.Current)
	}
	if effective.CurrentSource != paths.LegacyConfig {
		t.Fatalf("CurrentSource = %q", effective.CurrentSource)
	}
	if effective.ThemeDir != "/first/themes" {
		t.Fatalf("ThemeDir = %q", effective.ThemeDir)
	}
}

func TestBlockingConflictsOnlyConsiderHigherPrecedence(t *testing.T) {
	managed := "/etc/sddm.conf.d/99-paraelio-shell.conf"
	files := []ConfigFile{
		{Path: "/etc/sddm.conf.d/10-before.conf", Text: "[Theme]\nCurrent=ignored\n"},
		{Path: managed, Text: "[Theme]\nCurrent=amadeus\n"},
		{Path: "/etc/sddm.conf.d/zz-after.conf", Text: "[Theme]\nCurrent=other\n"},
		{Path: "/etc/sddm.conf", Text: "[Theme]\nThemeDir=/opt/themes\n"},
	}
	conflicts := blockingConflicts(files, "amadeus", "/usr/share/sddm/themes", managed)
	if len(conflicts) != 2 {
		t.Fatalf("conflicts = %#v", conflicts)
	}
	if conflicts[0].Key != "Current" || conflicts[0].Path != "/etc/sddm.conf.d/zz-after.conf" {
		t.Fatalf("unexpected first conflict: %#v", conflicts[0])
	}
	if conflicts[1].Key != "ThemeDir" || conflicts[1].Path != "/etc/sddm.conf" {
		t.Fatalf("unexpected second conflict: %#v", conflicts[1])
	}
}

func TestAnalyzeConflictsFindsTheWinningFile(t *testing.T) {
	managed := "/etc/sddm.conf.d/99-paraelio-shell.conf"
	files := []ConfigFile{
		{Path: managed, Text: "[Theme]\nCurrent=amadeus\nThemeDir=/usr/share/sddm/themes\n"},
		{Path: "/etc/sddm.conf.d/zz-local.conf", Text: "[Theme]\nCurrent=local\n"},
		{Path: "/etc/sddm.conf", Text: "[Theme]\nCurrent=final\n"},
	}
	conflicts := analyzeConflicts(files, managed)
	if len(conflicts) != 1 {
		t.Fatalf("conflicts = %#v", conflicts)
	}
	if conflicts[0].Winner != "/etc/sddm.conf" || conflicts[0].EffectiveValue != "final" {
		t.Fatalf("unexpected conflict: %#v", conflicts[0])
	}
	if len(conflicts[0].Overrides) != 2 {
		t.Fatalf("overrides = %#v", conflicts[0].Overrides)
	}
}

func TestWriteManagedConfigPreservesAndVerifies(t *testing.T) {
	paths := testPaths(t)
	writeTestFile(t, paths.ManagedConfig, "[General]\nNumlock=on\n\n[Theme]\nCurrent=old\nCursorTheme=breeze\n")

	if _, err := writeManagedConfig(paths, "amadeus", paths.SystemThemeDir); err != nil {
		t.Fatalf("writeManagedConfig: %v", err)
	}
	data, err := os.ReadFile(paths.ManagedConfig)
	if err != nil {
		t.Fatalf("read: %v", err)
	}
	text := string(data)
	if !strings.Contains(text, "Numlock=on") || !strings.Contains(text, "CursorTheme=breeze") {
		t.Fatalf("unrelated settings were lost:\n%s", text)
	}
	if themeValues(text)["Current"] != "amadeus" {
		t.Fatalf("Current was not written:\n%s", text)
	}
	info, err := os.Lstat(paths.ManagedConfig)
	if err != nil {
		t.Fatalf("lstat: %v", err)
	}
	if info.Mode().Perm() != 0o644 {
		t.Fatalf("mode = %o", info.Mode().Perm())
	}
	effective, _, _, err := verifyEffective(paths, "amadeus", paths.SystemThemeDir)
	if err != nil {
		t.Fatalf("verifyEffective: %v", err)
	}
	if effective.Current != "amadeus" {
		t.Fatalf("effective Current = %q", effective.Current)
	}
}

func TestVerifyEffectiveRefusesAnOverride(t *testing.T) {
	paths := testPaths(t)
	if _, err := writeManagedConfig(paths, "amadeus", paths.SystemThemeDir); err != nil {
		t.Fatalf("writeManagedConfig: %v", err)
	}
	writeTestFile(t, filepath.Join(paths.ConfigDir, "zz-local.conf"), "[Theme]\nCurrent=local\n")
	_, conflicts, _, err := verifyEffective(paths, "amadeus", paths.SystemThemeDir)
	if err == nil {
		t.Fatal("expected a conflict")
	}
	if helperErr, ok := err.(*helperError); !ok || helperErr.Code != "conflict" {
		t.Fatalf("unexpected error: %#v", err)
	}
	if len(conflicts) != 1 || conflicts[0].Key != "Current" {
		t.Fatalf("unexpected conflicts: %#v", conflicts)
	}
}

func TestStatusWorksWithoutSddm(t *testing.T) {
	paths := testPaths(t)
	status, err := buildStatus(paths, 1000)
	if err != nil {
		t.Fatalf("buildStatus: %v", err)
	}
	if status.SddmInstalled {
		t.Fatal("an empty temporary tree must not look like an SDDM installation")
	}
	if status.Privileged {
		t.Fatal("euid 1000 must not be privileged")
	}
	if status.ManagedPresent {
		t.Fatal("managed configuration must be absent")
	}
}

func TestRequirePrivilege(t *testing.T) {
	if err := requirePrivilege(1000); err == nil || err.Code != "permission_denied" {
		t.Fatalf("requirePrivilege(1000) = %#v", err)
	}
	if err := requirePrivilege(0); err != nil {
		t.Fatalf("requirePrivilege(0) = %v", err)
	}
}
