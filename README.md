# Custom Debian Image

This is an example of a custom, fully-automated Debian installation ISO.

## Building This ISO

This ISO file is pulled directly from the debian release mirror, and will pull
the latest `netinst` image.  This file is about 300MB, and will be downloaded
each build if it doesn't exist.

Required tools: `make`, `wget`, `fakeroot`, `bsdtar` (libarchive-tools) and
`genisoimage`.

The build runs as a normal user.  The ISO is extracted, edited and packaged
under `fakeroot`, so the image still gets root ownership while the files on disk
stay yours.  Just run:

```bash
make
```

The downloaded base image is cached in `cache/` and survives `make clean`; run
`make distclean` to fetch a fresh one.

## Upstream Reference

The procedure used here (along with the preseed file) is based on the examples
in the Debian wiki:

* https://wiki.debian.org/DebianInstaller/Preseed
* https://wiki.debian.org/DebianInstaller/Preseed/EditIso

## Assumptions Made

This image is built with a couple of assumptions:

1) The default user password will be changed immediately.  It's setup to be
   static, which is obviously very bad for any sort of production usage.
2) The installation is completely automated, and will overwrite the first hard
   drive the system sees (`/dev/sda`).
3) The image is not designed to be written to actual media like a CD or USB
   drive.  It's sole purpose is to boot virtual machines.  _In Theory_ it can be
   written to a plain CD, but this has never been tested.
