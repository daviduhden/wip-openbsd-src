# wip-openbsd-src

Standalone fork of selected OpenBSD userland utilities, compiled
independently of the CVS source tree.  Targets OpenBSD 7.9 and
OpenBSD 8.0.  Produces binaries intended to replace the
system-provided versions.

## Components

### pax (tar + cpio)

Archive tool with unveil(2), and pledge(2) in uncompressed modes, following
the POSIX.1-2024 pax/tar/cpio semantics: the default extraction
removes leading '/' from pathnames (POSIX C-1) and the tar
default block size is 10240 bytes (POSIX M-2).  Includes tar(1),
cpio(1), and pax(1) in a single multicall binary, compiled as
ISO C99.

### fvwm

FVWM 2.2.5 window manager with a same-user execution helper. Both Exec
and PipeRead commands run in the fvwm_exec helper (imsg(3)
protocol over a socketpair), which is started before the main
process locks its filesystem view and deliberately applies no
pledge(2)/unveil(2). Without execpromises, execve clears an inherited
unveil view; no execution promise is requested by these programs.  PipeRead
output is streamed back over IMSG_PIPEREAD_DATA messages and
parsed with the historical line semantics (bounded line lengths,
backslash-newline continuation, NUL truncation, nesting to
MAX_NESTING_DEPTH with per-frame bounded buffering), so PipeRead
commands are no longer restricted by the main process's unveil
sandbox.  The main process stays unpledged to launch modules and restart, retaining
its locked unveil view for parent pathname operations. Modules and xpmroot
apply their own pledge policies; FvwmCpp/FvwmM4 pledge their parent only
after creating the preprocessor child. Executed modules receive a fresh
filesystem view, not the controller's unveil rules.  Compiled as
ISO C99 with complete function prototypes; numeric configuration
parsing goes through FvwmParseInteger() (historical atoi(3)
prefix semantics with defined overflow behaviour) or strtonum(3)
for strict values.

### ext4fs

Fourth Extended Filesystem kernel driver (read/write, journal
recovery, extents, metadata checksums) and mount_ext4fs(8).
Not built here; the component stores the new files at
OpenBSD-relative paths plus the original patch and the hunks
for modified tree files, for copying into an OpenBSD checkout
(see [FETCHING.md](FETCHING.md) and
[ext4fs/README.md](ext4fs/README.md)).

Journal recovery verifies every descriptor tag before replay:
per-tag checksums are supported for jbd2 checksum v2 (16-bit,
truncated crc32c) and checksum v3 (full 32-bit crc32c), plus the
4-byte descriptor/revoke block tail checksums and commit and journal
superblock checksums. In checksum v1 mode, the scan checks the
transaction CRC32 when present. Plain JBD2 journals have no checksum.
Journals using async commits or fast commits are rejected at mount
time, as are unknown incompat feature bits.  The checksum input is
crc32c(seed = crc32c(~0, journal UUID), be32 sequence, journaled
block bytes), matching Linux jbd2.

Inode sizes are supported across the full ext4 range: any power of
two from 128 bytes up to the filesystem block size, with the
superblock extra-isize window validated (4-byte aligned, within the
inode) and per-inode i_extra_isize validated before use.  Extended
inode fields (nanosecond timestamps, checksum_hi) are only touched
when the serialized inode actually contains them, and the metadata
checksum covers exactly the bytes the ext4 definition requires, so
it is correct for 128-, 256-, 512-, 1024-, 2048-, and 4096-byte
inodes alike.

### stdckdint

Candidate ISO C23 `<stdckdint.h>` for the OpenBSD base system, plus a
separate FVWM vendored copy.  It is a patch-style contribution, not a
standalone build component: `stdckdint/include/stdckdint.h` and a regress
test are wired into the source tree with `stdckdint/stdckdint.patch`, and the
FVWM copy lives in `fvwm/compat/` so FVWM builds on an unmodified OpenBSD
installation that does not have the new libc header.  See
[stdckdint/README.md](stdckdint/README.md).

### libc

Import of the OpenBSD `-current` C library (`lib/libc`, `include`,
`lib/libpthread` manuals and the `lib/librthread` libpthread provider,
with the `sys` headers they need), plus original
implementations of the six ISO C standard headers the base system does
not install: `stdalign.h`, `stdnoreturn.h`, `stdatomic.h` and
`threads.h` from C11, and `stdbit.h` and `stdckdint.h` from C23.  It is a
patch-style contribution, not a standalone build component: the headers,
the libc sources, the regress tests and the manual pages are stored at
OpenBSD-source-relative paths inside `libc/`.  See
[libc/README.md](libc/README.md) for the implementation and
[libc/ISO-C-STATUS.md](libc/ISO-C-STATUS.md) for the current
conformance audit, compatibility limits and validation status.

## Build

### Requirements

pax:

* OpenBSD 7.9 or 8.0 base system with the compiler set:
  make(1), /usr/share/mk, and a C compiler.

fvwm:

* everything required for pax, plus Xenocara/X11 development
  files (xbase set): X11 headers and libraries under /usr/X11R6.

ext4fs:

* a complete matching OpenBSD source checkout and a source build
  environment.  It is not built from this repository.

OpenBSD 7.9 and 8.0 are targets. The existing static build review
used OpenBSD make(1) source and the 7.9 mk files. Native build and
runtime results must be recorded for each revision tested.

### Building

The top-level Makefile builds the standalone components:

```
$ make            # build pax and fvwm
$ make pax        # build only pax
$ make fvwm       # build only fvwm
$ make clean      # remove build artifacts
```

build.ksh is a thin wrapper around make(1) with environment
checks; the Makefiles are the single definition of the build
graph:

```
$ ./build.ksh all            # build everything (default)
$ ./build.ksh pax            # build only pax
$ ./build.ksh fvwm           # build only fvwm
$ ./build.ksh clean          # remove build artifacts
```

### Installing

Installation replaces the system binaries; run it as root or via
doas (never from inside the Makefiles):

```
$ doas make install
$ doas ./build.ksh all install
```

A single component can be installed on its own:

```
$ doas make install-pax       # install only pax
$ doas make install-fvwm      # install only fvwm
```

Prepare the install hierarchy before staging in an empty directory:

```sh
stage=/tmp/stage
mkdir -p "$stage/bin" "$stage/usr/share/man/man1" \
    "$stage/usr/X11R6/bin" "$stage/usr/X11R6/lib/X11/fvwm" \
    "$stage/usr/X11R6/include/X11/bitmaps" \
    "$stage/usr/X11R6/include/X11/pixmaps" "$stage/usr/X11R6/man/man1"
make DESTDIR="$stage" install
```

Use the equivalent paths when overriding installation directories.

Install destinations:

* pax: /bin/pax with hard links /bin/tar and /bin/cpio;
  man pages in /usr/share/man/man1.
* fvwm and xpmroot: /usr/X11R6/bin; modules, fvwm_exec helper,
  and default configuration in /usr/X11R6/lib/X11/fvwm; icons in
  /usr/X11R6/include/X11/{bitmaps,pixmaps}; man pages in
  /usr/X11R6/man/man.

Configuration examples are installed as system defaults and never
overwrite user files.

## Validation

`validate-make.sh` performs static validation of the build system:

```
$ ./validate-make.sh check
```

It parses every Makefile with BSD make syntax (using bmake with
stubbed /usr/share/mk includes, labelled syntax-only), scans for
GNU make constructs, enforces the C99 policy, and runs checkmake
and mbake in advisory roles with per-finding classification.
OpenBSD make(1) and /usr/share/mk remain authoritative; the script
reports failures only for findings that are genuinely actionable.

The remaining checkmake advisories are classified, not hidden:
`phonydeclared` is a false positive (the .PHONY declarations come
from the OpenBSD bsd.*.mk include chain, or the flagged targets are
real files), and `maxbodylength` is a generic GNU-make body-length
threshold that would only be satisfied by splitting OpenBSD recipes
into artificial helper targets.  These are build-validation
advisories, not source-code defects.

With a copy of the installed OpenBSD 7.9 /usr/share/mk available,
the script additionally expands the whole build graph against the
authoritative mk files:

```
$ OBSD_MK=/path/to/openbsd-7.9/usr/share/mk ./validate-make.sh check
```

The Makefile checker evaluates makefiles and can execute parse-time
commands even in a dry run. Run it against trusted trees. The manual
GitHub workflow can also validate a committed range and run the host suites.

## Tests

Host-side developer tests cover the pure parsing and decoding
logic: the FVWM tokenizer, the integer-argument parser
(FvwmParseInteger), the fvwm_exec imsg payload decoder, the
PipeRead line-assembly buffer, the jbd2 descriptor-tag parser and
checksum verification (csum v2/v3, truncation, corruption), and
the ext4 inode checksum across inode sizes (128-4096 bytes),
including superblock inode-size validation.  They run under
ASan/UBSan.  They need clang and X11 headers on the host and are
not part of the OpenBSD build.  The test Makefiles use BSD make
syntax, so use bmake on non-OpenBSD hosts:

```
$ bmake -C tests CC=clang run      # make(1) on OpenBSD
```

Set `X11INCS` to the directory holding the X11 headers when they
are not in the default locations (e.g. `X11INCS=-I/usr/local/include`).

The `libc` component has its own host-side harness, which compiles and
runs the ISO C headers and the C11 threads wrapper against the host C
library:

```
$ bmake -C libc/tests CC=clang run    # make(1) on OpenBSD
```

### Native acceptance

Use a disposable OpenBSD VM and stage installation in a separate directory.
Record the OS, architecture, compiler version and Git revisions for the
project, src and Xenocara. Verify that pax, tar and cpio are hard links to
one executable and exercise create, list, extract, append and early
selection with compressed archives where supported. In a disposable X11
session, verify FVWM startup, modules, Open Look hints, preprocessor error
reporting and complete PipeRead delivery across message boundaries. See
[ext4fs/README.md](ext4fs/README.md) and
[libc/ISO-C-STATUS.md](libc/ISO-C-STATUS.md) for the kernel and libc matrices.

## Security

Report vulnerabilities privately through GitHub Private Vulnerability
Reporting; see [.github/SECURITY.md](.github/SECURITY.md). Repository
security automation includes CodeQL default setup, Dependabot, Dependency
Review, secret scanning with push protection, and ShellCheck SARIF uploads;
see [docs/GITHUB-SECURITY.md](docs/GITHUB-SECURITY.md) and
[docs/SECURITY-ADVISORIES.md](docs/SECURITY-ADVISORIES.md).

Processes that no longer execute programs use staged pledge(2).
Launchers retain unveil where useful for their own pathname operations,
but stay unpledged to allow execution without the removed promise.
Unveil is cleared on execve without execpromises; it is not an inherited
application sandbox. See source code for per-process policy details.

## License

Components retain their original licenses (BSD, ISC).  New code
is ISC-licensed.  See individual source files for details.

Language compatibility and compiler extension exceptions are recorded in
[the C99 migration report](docs/C99-MIGRATION.md).
