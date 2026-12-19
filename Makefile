BUILD   := build
BASEURL := https://cdimage.debian.org/debian-cd/current/amd64/iso-cd
PATTERN := debian-13.*-netinst.iso

SOURCES := add-preseed.sh preseed.cfg isolinux.cfg install.sh $(wildcard install.d/*)

.PHONY: all clean
.DELETE_ON_ERROR:

all: $(BUILD)/preseed.iso

$(BUILD)/sums:
	mkdir -p $(BUILD)
	wget -q -O $@ $(BASEURL)/SHA256SUMS

$(BUILD)/debian.iso: $(BUILD)/sums
	line="$$(grep -e '$(PATTERN)' $< | head -n1)"; \
	test -n "$$line" || { echo "No image matching $(PATTERN) found" >&2; exit 1; }; \
	sum="$${line%% *}"; name="$${line##* }"; \
	echo "Found image $$name ($$sum)"; \
	wget --progress=dot:giga -O $@.tmp "$(BASEURL)/$$name" || exit 1; \
	echo "Checking SHA256 sum..."; \
	echo "$$sum  $@.tmp" | sha256sum -c - && mv $@.tmp $@

$(BUILD)/preseed.iso: $(BUILD)/debian.iso $(SOURCES)
	chmod -R u+w $(BUILD)/extract 2>/dev/null || true
	rm -rf $(BUILD)/extract
	mkdir -p $(BUILD)/extract
	bsdtar -C $(BUILD)/extract -xf $(BUILD)/debian.iso
	@echo "Adding preseed configuration..."
	bash add-preseed.sh preseed.cfg $(BUILD)/extract
	@echo "Packaging new ISO"
	genisoimage -r -J -b isolinux/isolinux.bin -c isolinux/boot.cat \
		-no-emul-boot -boot-load-size 4 -boot-info-table \
		-o $@ $(BUILD)/extract
	chmod a+rx $(BUILD)
	chmod a+r $@

clean:
	chmod -R u+w $(BUILD) 2>/dev/null || true
	rm -rf $(BUILD)
