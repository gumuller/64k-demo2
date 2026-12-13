# Run from the repository root with make -f docs/figures.mk figures.
include Makefile

PLATES = docs/images
WEBP = -c:v libwebp -quality 87 -compression_level 6
SCALE = scale=384:216:flags=lanczos
GUTTER = padding=4:margin=4:color=0x060811

build/figures: docs/figures.s $(SOURCES) Makefile | build
	$(AS) $(ASFLAGS) -o build/figures.o $<
	$(LD) $(LDFLAGS) -e figures -o $@ build/figures.o $(LDLIBS)

define gallery
	for t in $(3); do ./riptide -v 60 -s $$t -n 1; done | \
		$(FFMPEG) $(RAWVIDEO) -i pipe:0 -vf '$(SCALE),tile=$(2):$(GUTTER)' \
		$(WEBP) -frames:v 1 $(PLATES)/$(1).webp
endef

.PHONY: figures
figures: riptide build/figures
	@./riptide -h >/dev/null
	mkdir -p $(PLATES)
	./build/figures | $(FFMPEG) $(RAWVIDEO) -i pipe:0 \
		-vf '$(SCALE),tile=3x1:$(GUTTER)' $(WEBP) -frames:v 3 -f image2 build/pass-%d.webp
	mv build/pass-1.webp $(PLATES)/fire.webp
	mv build/pass-2.webp $(PLATES)/water.webp
	mv build/pass-3.webp $(PLATES)/glow.webp
	$(call gallery,riptide,3x2,1740 14600 28610 81700 99550 115500)
	$(call gallery,eclipse,3x1,34100 35460 36060)
	$(call gallery,tunnel,3x1,43700 47600 52700)
	$(call gallery,horizon,3x1,70500 71100 72300)
	$(call gallery,mercury,3x1,85000 87017 92400)
	$(call gallery,collapse,3x1,106200 107240 107670)
	$(call gallery,coda,3x1,112030 118000 126700)
