# From Zero to Demo: the code

Every listing and every exercise solution from the book *From Zero to Demo: Writing an Amiga 1200
Demo in 68000 Assembly*. By the last chapter they add up to **Zero**, a complete AGA demo with its
own music.

## Getting the code onto your Amiga

**`ZEROCODE.ADF`** is a floppy disk image with all of it, one drawer per chapter. Insert it in
your emulator, or write it to a disk or a Gotek for a real A1200, then copy it to the hard disk as
Chapter 0 describes:

```
copy ZeroCode: ZERO: ALL CLONE
```

The same files are in [`code/`](code/) as plain text, for reading on your PC.

## What's here

| Path | Contents |
|---|---|
| `code/chNN/step1.s`… | Each chapter's steps, in the order the book builds them |
| `code/chNN/exercise/` | Solutions to the ★★ and ★★★ exercises: `ex1.s`, `ex2.s` |
| `code/common/startup.s` | Takes the machine over from the OS and gives it back (Chapter 3) |
| `code/ch18/zero.s` | The finished demo. It INCLUDEs `music.s` and the part files `p1-intro.s`… |
| `tools/make-install-adf.sh` | Builds Chapter 0's `Install.adf`: downloads LhA, ReqTools and AsmPro from [Aminet](https://aminet.net) |
| `tools/make-code-adf.sh` | Rebuilds `ZEROCODE.ADF` from `code/` |

Both scripts need `xdftool` from [amitools](https://github.com/cnvogelg/amitools)
(`pip install amitools`). The install script also needs `curl` and `unzip`.

## What you need

An Amiga 1200, or anything that behaves like one (AGA chipset, 68020, Kickstart 3.1), with
Workbench 3.1 and AsmPro 1.22. That can be a real machine, an emulator such as WinUAE, FS-UAE or
Amiberry, or an FPGA Amiga. Kickstart and Workbench are commercial: use your own copies, or buy
them. They aren't in this repository, and never will be.

## Licence

The code is under the [MIT licence](LICENSE): use it in your own demos, keep the notice.
The book's text and pictures are not part of this repository.

## Errata

Found a mistake in the book or the code? Open an issue.
