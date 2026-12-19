BUILD   := build
# Downloaded base image, kept across `make clean` so repeated test builds don't refetch it
CACHE   := cache
BASEURL := https://cdimage.debian.org/debian-cd/current/amd64/iso-cd
PATTERN := debian-13.*-netinst.iso

SOURCES := add-preseed.sh preseed.cfg isolinux.cfg install.sh $(wildcard install.d/*)

.PHONY: all clean distclean
.DELETE_ON_ERROR:

all: $(BUILD)/preseed.iso

$(CACHE)/sums:
	mkdir -p $(CACHE)
	chmod a+rx $(CACHE)
	wget -q -O $@ $(BASEURL)/SHA256SUMS

# sums is order-only: a refreshed sums file must not force a redownload of the image
$(CACHE)/debian.iso: | $(CACHE)/sums
	line="$$(grep -e '$(PATTERN)' $(CACHE)/sums | head -n1)"; \
	test -n "$$line" || { echo "No image matching $(PATTERN) found" >&2; exit 1; }; \
	sum="$${line%% *}"; name="$${line##* }"; \
	echo "Found image $$name ($$sum)"; \
	wget --progress=dot:giga -O $@.tmp "$(BASEURL)/$$name" || exit 1; \
	echo "Checking SHA256 sum..."; \
	echo "$$sum  $@.tmp" | sha256sum -c - && chmod a+r $@.tmp && mv $@.tmp $@

$(BUILD)/preseed.iso: $(CACHE)/debian.iso $(SOURCES)
	chmod -R u+w $(BUILD)/extract 2>/dev/null || true
	rm -rf $(BUILD)/extract
	mkdir -p $(BUILD)/extract
	@# One fakeroot session for extract, edit and package, so the tree looks root owned
	@# throughout while every real file stays owned by us (and rm needs no privileges).
	fakeroot -- sh -ec '\
		bsdtar -C $(BUILD)/extract -xf $(CACHE)/debian.iso; \
		chmod -R u+w $(BUILD)/extract; \
		echo "Adding preseed configuration..."; \
		bash add-preseed.sh preseed.cfg $(BUILD)/extract; \
		echo "Packaging new ISO"; \
		genisoimage -r -J -b isolinux/isolinux.bin -c isolinux/boot.cat \
			-no-emul-boot -boot-load-size 4 -boot-info-table \
			-o $@ $(BUILD)/extract'
	chmod a+rx $(BUILD)
	chmod a+r $@

clean:
	chmod -R u+w $(BUILD) 2>/dev/null || true
	rm -rf $(BUILD)

# Also drop the cached base image and checksums, forcing a fresh download
distclean: clean
	rm -rf $(CACHE)
