package main

import (
	"context"
	"errors"
	"io"
	"os"
	"os/exec"
	"path"
	"path/filepath"
	"strings"
	"syscall"
	"time"
)

const (
	maxThemeFiles     = 10000
	maxThemeBytes     = 256 << 20
	maxThemeFileBytes = 64 << 20
	maxConfigFileSize = 1 << 20
)

// validThemeID is intentionally stricter than the filesystem. The identifier is
// used as one path component below the fixed theme directory, so separators,
// control characters, leading dots and dot-dot are never accepted.
func validThemeID(id string) bool {
	if len(id) == 0 || len(id) > 64 {
		return false
	}
	if id == "." || id == ".." || strings.Contains(id, "..") {
		return false
	}
	first := id[0]
	if !((first >= 'a' && first <= 'z') || (first >= 'A' && first <= 'Z') || (first >= '0' && first <= '9')) {
		return false
	}
	for i := 0; i < len(id); i++ {
		c := id[i]
		valid := (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '.' || c == '_' || c == '-'
		if !valid {
			return false
		}
	}
	if id[len(id)-1] == '.' {
		return false
	}
	return true
}

func containsControl(value string) bool {
	for _, r := range value {
		if r < 0x20 || r == 0x7f {
			return true
		}
	}
	return false
}

// normalizeAbsolutePath cleans a user-provided absolute path without following
// symlinks. Callers that touch the filesystem must additionally use
// resolvedInside() or openNoFollow().
func normalizeAbsolutePath(value string) (string, error) {
	if !filepath.IsAbs(value) {
		return "", fail("invalid_path", "expected an absolute path", exitValidation)
	}
	if containsControl(value) {
		return "", fail("invalid_path", "path contains control characters", exitValidation)
	}
	if strings.ContainsRune(value, '\\') {
		return "", fail("invalid_path", "path contains an unsupported backslash", exitValidation)
	}
	cleaned := filepath.Clean(value)
	if !filepath.IsAbs(cleaned) {
		return "", fail("invalid_path", "path escapes the filesystem root", exitValidation)
	}
	return cleaned, nil
}

// validRelPath returns a cleaned, safe relative path. Absolute paths and any
// dot-dot segment are rejected even when filepath.Clean would cancel them.
func validRelPath(value string) (string, bool) {
	if value == "" || path.IsAbs(value) || containsControl(value) || strings.ContainsRune(value, '\\') {
		return "", false
	}
	parts := strings.Split(value, "/")
	cleanParts := make([]string, 0, len(parts))
	for _, part := range parts {
		if part == "" || part == "." {
			continue
		}
		if part == ".." {
			return "", false
		}
		cleanParts = append(cleanParts, part)
	}
	if len(cleanParts) == 0 {
		return "", false
	}
	return path.Join(cleanParts...), true
}

func isPathInside(parent, child string) bool {
	rel, err := filepath.Rel(parent, child)
	if err != nil {
		return false
	}
	return rel == "." || (rel != ".." && !strings.HasPrefix(rel, ".."+string(filepath.Separator)))
}

// resolvedInside follows symlinks and confirms that target still lives inside
// base. It is used for the final check before reading or copying a file.
func resolvedInside(base, target string) error {
	resolvedBase, err := filepath.EvalSymlinks(base)
	if err != nil {
		return fail("not_found", "cannot resolve "+base, exitNotFound)
	}
	resolvedTarget, err := filepath.EvalSymlinks(target)
	if err != nil {
		return fail("not_found", "cannot resolve "+target, exitNotFound)
	}
	if !isPathInside(resolvedBase, resolvedTarget) {
		return fail("unsafe_path", "path escapes the theme directory", exitValidation, target)
	}
	return nil
}

func lstat(pathValue string) (os.FileInfo, error) {
	info, err := os.Lstat(pathValue)
	if err != nil {
		if errors.Is(err, os.ErrNotExist) {
			return nil, fail("not_found", "not found: "+pathValue, exitNotFound)
		}
		return nil, fail("io_error", "cannot inspect "+pathValue, exitIO)
	}
	return info, nil
}

func checkDirectoryNoSymlink(pathValue string) (os.FileInfo, error) {
	info, err := lstat(pathValue)
	if err != nil {
		return nil, err
	}
	if info.Mode()&os.ModeSymlink != 0 {
		return nil, fail("unsafe_path", "refusing to use a symbolic link: "+pathValue, exitValidation)
	}
	if !info.IsDir() {
		return nil, fail("invalid_path", "not a directory: "+pathValue, exitValidation)
	}
	return info, nil
}

func openNoFollow(pathValue string) (*os.File, error) {
	expected, err := lstat(pathValue)
	if err != nil {
		return nil, err
	}
	absolute, err := filepath.Abs(pathValue)
	if err != nil {
		return nil, fail("invalid_path", "cannot resolve "+pathValue, exitValidation)
	}
	parent, err := os.Open("/")
	if err != nil {
		return nil, fail("io_error", "cannot open the filesystem root", exitIO)
	}

	// Resolve every component relative to an open directory. O_NOFOLLOW on
	// the final file alone would still follow a replaced ancestor.
	parts := strings.Split(strings.TrimPrefix(absolute, "/"), "/")
	for _, part := range parts[:len(parts)-1] {
		fd, err := syscall.Openat(int(parent.Fd()), part, syscall.O_RDONLY|syscall.O_DIRECTORY|syscall.O_NOFOLLOW|syscall.O_CLOEXEC, 0)
		parent.Close()
		if err != nil {
			return nil, fileOpenError(pathValue, err)
		}
		parent = os.NewFile(uintptr(fd), part)
	}
	defer parent.Close()

	fd, err := syscall.Openat(int(parent.Fd()), parts[len(parts)-1], syscall.O_RDONLY|syscall.O_NOFOLLOW|syscall.O_CLOEXEC|syscall.O_NONBLOCK, 0)
	if err != nil {
		return nil, fileOpenError(pathValue, err)
	}
	file := os.NewFile(uintptr(fd), pathValue)
	info, err := file.Stat()
	if err != nil {
		file.Close()
		return nil, fail("io_error", "cannot inspect "+pathValue, exitIO)
	}
	if !info.Mode().IsRegular() || !os.SameFile(info, expected) {
		file.Close()
		return nil, fail("unsafe_path", "the file changed before it could be opened", exitValidation, pathValue)
	}

	return file, nil
}

func fileOpenError(pathValue string, err error) error {
	switch {
	case errors.Is(err, os.ErrNotExist):
		return fail("not_found", "not found: "+pathValue, exitNotFound)
	case errors.Is(err, syscall.ELOOP), errors.Is(err, syscall.ENOTDIR):
		return fail("unsafe_symlink", "refusing to follow a symbolic link or non-directory ancestor: "+pathValue, exitValidation)
	default:
		return fail("io_error", "cannot open "+pathValue, exitIO)
	}
}

func readRegularFile(pathValue string, limit int64) (string, error) {
	info, err := lstat(pathValue)
	if err != nil {
		return "", err
	}
	if info.Mode()&os.ModeSymlink != 0 {
		return "", fail("unsafe_symlink", "refusing to read a symbolic link: "+pathValue, exitValidation)
	}
	if !info.Mode().IsRegular() {
		return "", fail("invalid_path", "not a regular file: "+pathValue, exitValidation)
	}
	if info.Size() > limit {
		return "", fail("file_too_large", "file is too large: "+pathValue, exitValidation)
	}
	file, err := openNoFollow(pathValue)
	if err != nil {
		return "", err
	}
	defer file.Close()
	data, err := io.ReadAll(io.LimitReader(file, limit+1))
	if err != nil {
		return "", fail("io_error", "cannot read "+pathValue, exitIO)
	}
	if int64(len(data)) > limit {
		return "", fail("file_too_large", "file is too large: "+pathValue, exitValidation)
	}
	return string(data), nil
}

func chownRoot(pathValue string) error {
	if os.Geteuid() != 0 {
		return nil
	}
	if err := os.Chown(pathValue, 0, 0); err != nil {
		return fail("io_error", "cannot set root ownership on "+pathValue, exitIO)
	}
	return nil
}

func syncDir(dir string) {
	handle, err := os.Open(dir)
	if err != nil {
		return
	}
	defer handle.Close()
	_ = handle.Sync()
}

// copyThemeTree copies a theme without following symlinks, device nodes or
// other special files. The destination must not exist yet. Partial copies are
// removed by the caller.
func copyThemeTree(source, destination string) ([]string, error) {
	warnings := []string{}
	files := 0
	var totalBytes int64

	err := filepath.WalkDir(source, func(pathValue string, entry os.DirEntry, walkErr error) error {
		if walkErr != nil {
			return fail("io_error", "cannot read "+pathValue, exitIO)
		}
		if pathValue == source {
			return nil
		}
		relative, err := filepath.Rel(source, pathValue)
		if err != nil {
			return fail("io_error", "cannot compute a relative path", exitIO)
		}
		target := filepath.Join(destination, relative)
		info, err := entry.Info()
		if err != nil {
			return fail("io_error", "cannot inspect "+pathValue, exitIO)
		}

		if info.Mode()&os.ModeSymlink != 0 {
			return fail("unsafe_symlink", "the theme contains a symbolic link", exitValidation, relative)
		}
		if info.IsDir() {
			if err := os.MkdirAll(target, 0o755); err != nil {
				return fail("io_error", "cannot create "+target, exitIO)
			}
			if err := os.Chmod(target, 0o755); err != nil {
				return fail("io_error", "cannot set permissions on "+target, exitIO)
			}
			if err := chownRoot(target); err != nil {
				return err
			}
			return nil
		}
		if !info.Mode().IsRegular() {
			return fail("unsupported_file", "the theme contains a special file", exitValidation, relative)
		}
		if info.Size() > maxThemeFileBytes {
			return fail("file_too_large", "a theme file is larger than the limit", exitValidation, relative)
		}
		files++
		if files > maxThemeFiles {
			return fail("too_many_files", "the theme contains too many files", exitValidation)
		}
		totalBytes += info.Size()
		if totalBytes > maxThemeBytes {
			return fail("theme_too_large", "the theme exceeds the size limit", exitValidation)
		}

		sourceFile, err := openNoFollow(pathValue)
		if err != nil {
			return err
		}

		targetFile, err := os.OpenFile(target, os.O_WRONLY|os.O_CREATE|os.O_EXCL|syscall.O_NOFOLLOW, 0o644)
		if err != nil {
			sourceFile.Close()
			return fail("io_error", "cannot create "+target, exitIO)
		}
		written, copyErr := io.Copy(targetFile, io.LimitReader(sourceFile, maxThemeFileBytes+1))
		syncErr := targetFile.Sync()
		closeErr := targetFile.Close()
		sourceCloseErr := sourceFile.Close()
		if copyErr != nil || syncErr != nil || closeErr != nil || sourceCloseErr != nil || written != info.Size() {
			return fail("io_error", "cannot copy "+relative, exitIO)
		}
		if err := os.Chmod(target, 0o644); err != nil {
			return fail("io_error", "cannot set permissions on "+target, exitIO)
		}
		if err := chownRoot(target); err != nil {
			return err
		}
		return nil
	})
	if err != nil {
		return warnings, err
	}
	return warnings, nil
}

func requireDirectoryNoSymlink(dir string) error {
	info, err := os.Lstat(dir)
	if errors.Is(err, os.ErrNotExist) {
		if err := os.MkdirAll(dir, 0o755); err != nil {
			return fail("io_error", "cannot create "+dir, exitIO)
		}
		info, err = os.Lstat(dir)
	}
	if err != nil {
		return fail("io_error", "cannot inspect "+dir, exitIO)
	}
	if info.Mode()&os.ModeSymlink != 0 {
		return fail("unsafe_path", "refusing to use a symbolic link as a configuration directory", exitValidation, dir)
	}
	if !info.IsDir() {
		return fail("invalid_path", "not a directory: "+dir, exitValidation)
	}
	return nil
}

// packageOwnership is a variable so tests can exercise the decision logic without
// spawning a package manager. known=false means ownership could not be
// determined, which is treated conservatively by removal.
var packageOwnership = realPackageOwnership

func realPackageOwnership(pathValue string) (owned bool, known bool) {
	type tool struct {
		name string
		args []string
	}
	tools := []tool{
		{name: "pacman", args: []string{"-Qo", "--", pathValue}},
		{name: "dpkg-query", args: []string{"-S", pathValue}},
		{name: "rpm", args: []string{"-qf", pathValue}},
	}
	foundTool := false
	for _, candidate := range tools {
		binary, err := exec.LookPath(candidate.name)
		if err != nil {
			continue
		}
		foundTool = true
		ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		command := exec.CommandContext(ctx, binary, candidate.args...)
		output, runErr := command.CombinedOutput()
		cancel()
		if runErr == nil {
			return true, true
		}
		var exitErr *exec.ExitError
		if errors.As(runErr, &exitErr) && exitErr.ExitCode() == 1 {
			// "No package owns <path>" is a definitive negative answer.
			return false, true
		}
		_ = output
	}
	return false, !foundTool
}

func themePackageOwnership(themeDir string, info *ThemeInfo) (owned bool, known bool) {
	if info == nil {
		owned, known = packageOwnership(themeDir)
		return owned, known
	}
	targets := []string{themeDir, filepath.Join(themeDir, "metadata.desktop")}
	if info.MainScript != "" {
		targets = append(targets, filepath.Join(themeDir, filepath.FromSlash(info.MainScript)))
	}
	allKnown := true
	for _, target := range targets {
		if _, err := os.Lstat(target); err != nil {
			continue
		}
		targetOwned, targetKnown := packageOwnership(target)
		if targetOwned {
			return true, true
		}
		if !targetKnown {
			allKnown = false
		}
	}
	return false, allKnown
}

// verifySelfIntegrity refuses to run privileged commands from a binary that a
// non-root user could replace. pkexec performs its own checks, but a second
// check keeps a manually invoked helper from silently trusting a user-writable
// executable.
func verifySelfIntegrity() error {
	executable, err := os.Executable()
	if err != nil {
		return fail("integrity_check", "cannot resolve the helper executable", exitPermission)
	}
	info, err := os.Stat(executable)
	if err != nil {
		return fail("integrity_check", "cannot inspect the helper executable", exitPermission)
	}
	stat, ok := info.Sys().(*syscall.Stat_t)
	if !ok || stat.Uid != 0 {
		return fail("integrity_check",
			"the helper must be owned by root; install it with tools/sddm-helper/install.sh",
			exitPermission)
	}
	if info.Mode().Perm()&0o022 != 0 {
		return fail("integrity_check",
			"the helper must not be writable by group or others",
			exitPermission)
	}
	return nil
}
