// Command paraelio-sddm-helper performs the privileged part of the SDDM theme
// manager. It is intentionally small, has no dependency outside the standard
// library and never executes a shell.
//
// All commands print one JSON document on stdout, including errors. Exit codes
// are stable so the QML side can distinguish authentication from validation and
// configuration conflicts.
package main

import (
	"encoding/json"
	"fmt"
	"io"
	"os"
	"strings"
)

const version = "1.0.0"

const (
	exitOK         = 0
	exitUsage      = 2
	exitValidation = 3
	exitConflict   = 4
	exitNotFound   = 5
	exitPermission = 6
	exitPackage    = 7
	exitIO         = 8
)

// Paths keeps every filesystem location in one place. Tests inject a temporary
// tree instead of touching the real SDDM configuration.
type Paths struct {
	SystemThemeDir    string
	VendorConfigDir   string
	ConfigDir         string
	LegacyConfig      string
	ManagedConfig     string
	StateDir          string
	HelperPath        string
	SddmBinaries      []string
	PersonalThemeDirs []string
}

func defaultPaths() Paths {
	return Paths{
		SystemThemeDir:  "/usr/share/sddm/themes",
		VendorConfigDir: "/usr/lib/sddm/sddm.conf.d",
		ConfigDir:       "/etc/sddm.conf.d",
		LegacyConfig:    "/etc/sddm.conf",
		ManagedConfig:   "/etc/sddm.conf.d/99-paraelio-shell.conf",
		StateDir:        "/var/lib/paraelio-sddm",
		HelperPath:      "/usr/bin/paraelio-sddm-helper",
		SddmBinaries:    []string{"/usr/bin/sddm", "/usr/sbin/sddm"},
	}
}

type ErrorInfo struct {
	Code    string   `json:"code"`
	Message string   `json:"message"`
	Details []string `json:"details,omitempty"`
}

type Response struct {
	OK        bool        `json:"ok"`
	Command   string      `json:"command"`
	Version   string      `json:"version,omitempty"`
	Theme     *ThemeInfo  `json:"theme,omitempty"`
	Installed string      `json:"installed,omitempty"`
	Removed   string      `json:"removed,omitempty"`
	Effective *Effective  `json:"effective,omitempty"`
	Conflicts []Conflict  `json:"conflicts,omitempty"`
	Warnings  []string    `json:"warnings,omitempty"`
	Status    *StatusInfo `json:"status,omitempty"`
	Error     *ErrorInfo  `json:"error,omitempty"`
}

type helperError struct {
	Code    string
	Message string
	Details []string
	Exit    int
}

func (e *helperError) Error() string {
	return e.Message
}

func fail(code, message string, exit int, details ...string) *helperError {
	return &helperError{Code: code, Message: message, Exit: exit, Details: details}
}

func emit(w io.Writer, response Response) {
	data, err := json.MarshalIndent(response, "", "  ")
	if err != nil {
		// The response only contains strings and slices; this cannot fail in
		// practice, but never leave stdout empty.
		data = []byte(`{"ok":false,"command":"internal","error":{"code":"encode_failed","message":"could not encode the response"}}`)
	}
	fmt.Fprintln(w, string(data))
}

func errorResponse(command string, err *helperError) Response {
	return Response{
		OK:      false,
		Command: command,
		Error:   &ErrorInfo{Code: err.Code, Message: err.Message, Details: err.Details},
	}
}

func main() {
	os.Exit(run(os.Args[1:], os.Stdout, os.Stderr, os.Geteuid()))
}

func run(args []string, stdout, stderr io.Writer, euid int) (exit int) {
	_ = stderr
	defer func() {
		if recovered := recover(); recovered != nil {
			emit(stdout, errorResponse("internal", fail("internal_error", "the helper aborted unexpectedly", exitIO)))
			exit = exitIO
		}
	}()

	if len(args) == 0 {
		err := fail("usage", "usage: paraelio-sddm-helper <status|version|apply|install|remove> [argument]", exitUsage)
		emit(stdout, errorResponse("none", err))
		return exitUsage
	}

	command := args[0]
	paths := defaultPaths()

	switch command {
	case "version":
		emit(stdout, Response{OK: true, Command: command, Version: version})
		return exitOK

	case "status":
		if len(args) != 1 {
			return usageError(stdout, command)
		}
		status, err := buildStatus(paths, euid)
		if err != nil {
			return emitError(stdout, command, err)
		}
		emit(stdout, Response{OK: true, Command: command, Version: version, Status: status})
		return exitOK

	case "apply":
		if err := requirePrivilege(euid); err != nil {
			return emitError(stdout, command, err)
		}
		if err := verifySelfIntegrity(); err != nil {
			return emitError(stdout, command, err)
		}
		if len(args) != 2 {
			return usageError(stdout, command)
		}
		theme, effective, warnings, err := applyTheme(paths, args[1], requestingUID())
		if err != nil {
			return emitError(stdout, command, err)
		}
		emit(stdout, Response{
			OK:        true,
			Command:   command,
			Theme:     theme,
			Effective: effective,
			Warnings:  warnings,
		})
		return exitOK

	case "install":
		if err := requirePrivilege(euid); err != nil {
			return emitError(stdout, command, err)
		}
		if err := verifySelfIntegrity(); err != nil {
			return emitError(stdout, command, err)
		}
		if len(args) != 2 {
			return usageError(stdout, command)
		}
		theme, installed, warnings, err := installTheme(paths, args[1])
		if err != nil {
			return emitError(stdout, command, err)
		}
		emit(stdout, Response{
			OK:        true,
			Command:   command,
			Theme:     theme,
			Installed: installed,
			Warnings:  warnings,
		})
		return exitOK

	case "remove":
		if err := requirePrivilege(euid); err != nil {
			return emitError(stdout, command, err)
		}
		if err := verifySelfIntegrity(); err != nil {
			return emitError(stdout, command, err)
		}
		if len(args) != 2 {
			return usageError(stdout, command)
		}
		removed, warnings, err := removeTheme(paths, args[1])
		if err != nil {
			return emitError(stdout, command, err)
		}
		emit(stdout, Response{
			OK:       true,
			Command:  command,
			Removed:  removed,
			Warnings: warnings,
		})
		return exitOK

	default:
		err := fail("unknown_command", "unknown command \""+strings.TrimSpace(command)+"\"", exitUsage,
			"accepted commands: status, version, apply, install, remove")
		emit(stdout, errorResponse(command, err))
		return exitUsage
	}
}

func usageError(stdout io.Writer, command string) int {
	err := fail("usage", "wrong number of arguments for "+command, exitUsage)
	emit(stdout, errorResponse(command, err))
	return exitUsage
}

func emitError(stdout io.Writer, command string, err error) int {
	helperErr, ok := err.(*helperError)
	if !ok {
		helperErr = fail("internal_error", err.Error(), exitIO)
	}
	emit(stdout, errorResponse(command, helperErr))
	if helperErr.Exit <= 0 {
		return exitIO
	}
	return helperErr.Exit
}

func requirePrivilege(euid int) *helperError {
	if euid != 0 {
		return fail("permission_denied",
			"this command must run as root; pass it through pkexec so Polkit can authenticate the request",
			exitPermission)
	}
	return nil
}
