/* SPDX-License-Identifier: GPL-2.0-or-later */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

#include "board.h"
#include "fpvos-bytes.h"
#include "fpvos-bundle.h"
static int hash_matches(const char *path, const unsigned char *expected)
{
	int fds[2], status;
	char hash[65] = {0};
	if (pipe(fds))
		return 0;
	pid_t p = fork();
	if (p < 0) {
		close(fds[0]);
		close(fds[1]);
		return 0;
	}
	if (!p) {
		dup2(fds[1], 1);
		close(fds[0]);
		close(fds[1]);
		execlp("sha256sum", "sha256sum", path, (char *)NULL);
		_exit(127);
	}
	close(fds[1]);
	size_t n = 0;
	while (n < 64) {
		ssize_t r = read(fds[0], hash + n, 64 - n);
		if (r < 0 && errno == EINTR)
			continue;
		if (r <= 0)
			break;
		n += r;
	}
	/* Drain the filename so the producer cannot receive SIGPIPE. */
	char discard[256];
	while (read(fds[0], discard, sizeof(discard)) > 0) {
	}
	close(fds[0]);
	while (waitpid(p, &status, 0) < 0)
		if (errno != EINTR)
			return 0;
	return n == 64 && WIFEXITED(status) && !WEXITSTATUS(status) && !memcmp(hash, expected, 64);
}
int main(int argc, char **argv)
{
	if (argc != 3) {
		fprintf(stderr, "usage: %s PACKAGE PRIVATE_OUTPUT_DIRECTORY\n", argv[0]);
		return 2;
	}
	int result = 1, fd = -1;
	/* Run 49: name the failing stage - one generic message made a hash
	 * mismatch, a wrong-board package and a truncated upload read the
	 * same in a recovery log. Exit codes unchanged. */
	const char *why = "invalid/incompatible package or I/O failure";
	FILE *in = NULL;
	unsigned char h[512], *buf = NULL;
	struct stat st;
	char path[1024];
	if (lstat(argv[2], &st) || !S_ISDIR(st.st_mode) || st.st_uid != geteuid() ||
	    (st.st_mode & 077)) {
		why = "output directory is not a private directory owned by this user";
		goto done;
	}
	fd = open(argv[1], O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
	if (fd < 0 || fstat(fd, &st) || !S_ISREG(st.st_mode) || st.st_size < 512) {
		why = "package cannot be opened, is not a regular file, or is under 512 bytes";
		goto done;
	}
	in = fdopen(fd, "rb");
	if (!in)
		goto done;
	fd = -1;
	/* The header alone: names, sizes, hashes and CRC (fpvos-bundle.h). */
	if (fread(h, 1, 512, in) != 512 || !fpvos_bundle_header_valid(h, (uint64_t)st.st_size)) {
		why = "bundle header invalid (magic/board/sizes/CRC) - wrong board or truncated package";
		goto done;
	}
	unsigned kind = fpvos_get_le32(h + 88), count = fpvos_get_le32(h + 20);
	for (unsigned i = 0; i < count; i++) {
		unsigned char *entry = h + 96 + 104 * i;
		uint32_t n = fpvos_get_le32(entry + 32);
		buf = malloc(n);
		if (!buf || fread(buf, 1, n, in) != n || !fpvos_board_image_valid(i, buf, n, kind)) {
			why = "an image is truncated or not valid for this board";
			goto done;
		}
		if (snprintf(path, sizeof(path), "%s/%s", argv[2], fpvos_board.names[i]) >= (int)sizeof(path))
			goto done;
		fd = open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0600);
		if (fd < 0)
			goto done;
		size_t pos = 0;
		while (pos < n) {
			ssize_t k = write(fd, buf + pos, n - pos);
			if (k < 0 && errno == EINTR)
				continue;
			if (k <= 0)
				goto done;
			pos += k;
		}
		if (fsync(fd))
			goto done;
		if (close(fd)) {
			fd = -1;
			goto done;
		}
		fd = -1;
		free(buf);
		buf = NULL;
		if (!hash_matches(path, entry + 36)) {
			why = "image sha256 does not match the bundle header (corrupt upload)";
			goto done;
		}
	}
	result = 0;
	puts("fpvOS package integrity verified; unsigned, no version-order policy");
done:
	free(buf);
	if (in)
		fclose(in);
	if (fd >= 0)
		close(fd);
	if (result)
		fprintf(stderr, "package rejected: %s\n", why);
	return result;
}
