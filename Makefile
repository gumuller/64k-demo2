SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.DELETE_ON_ERROR:

AS = as
LD = ld
ASFLAGS = --64 -g -I src
LDFLAGS = -m elf_x86_64 -z noseparate-code -z noexecstack --hash-style=gnu --dynamic-linker /lib64/ld-linux-x86-64.so.2
LDLIBS = -lSDL2
SOURCES := $(wildcard src/*.s src/*.inc)
FRAME_BYTES := 2073600
FRAMES := 7920
SOUND_BYTES := 50688000
RAWVIDEO := -f rawvideo -pixel_format rgba -video_size 960x540
RAWAUDIO := -f f32le -ar 48000 -ac 2
FFMPEG := ffmpeg -y -hide_banner -loglevel error
SCENES := 1740 14600 28610 35520 43700 52700 65600 81700 87017 99550 110300 115500
STARTS := 0 12000 24000 36000 48000 60000 72000 84000 96000 108000 120000
CLIPS := $(addprefix build/shot-,$(addsuffix .mp4,$(STARTS)))

.PHONY: all clean run check check-full size movie preview music release
all: riptide

build dist:
	mkdir -p $@

build/riptide.o: $(SOURCES) Makefile | build
	$(AS) $(ASFLAGS) -o $@ src/riptide.s

build/riptide.dbg: build/riptide.o
	$(LD) $(LDFLAGS) -o $@ $< $(LDLIBS)

riptide: build/riptide.dbg
	strip --strip-all -o $@ $<
	@bytes=$$(wc -c < $@); printf "%s bytes / 65536\n" "$$bytes"; test "$$bytes" -le 65536

size: riptide
	size riptide
	wc -c riptide

run: riptide
	./riptide

build/controls: tests/controls.s $(SOURCES) Makefile | build
	$(AS) $(ASFLAGS) -o build/controls.o $<
	$(LD) $(LDFLAGS) --wrap=SDL_PollEvent -o $@ build/controls.o $(LDLIBS)

# No display server, audio hardware, media files or FFmpeg needed here.
check: riptide build/controls
	@test "$$(wc -c < riptide)" -le 65536
	@echo "Checking options and output sizes"
	@./riptide -h >/dev/null
	@for args in '-v 0' '-v 121' '-v 1 -n 0' '-s 132000 -v 1' '-v 1 -s -1' '-a -v 60' '-v abc'; do \
		code=0; timeout 5s ./riptide $$args >/dev/null 2>&1 || code=$$?; test $$code -eq 1; \
	done
	@bytes=$$(timeout 20s ./riptide -a | wc -c); test "$$bytes" -eq $(SOUND_BYTES)
	@bytes=$$(timeout 60s ./riptide -v 2 | wc -c); test "$$bytes" -eq $$((264 * $(FRAME_BYTES)))
	@echo "Checking scene boundaries, seeking and the final fade"
	@timeout 20s ./riptide -v 10 -s 59000 -n 121 | tail -c $(FRAME_BYTES) | \
		cmp - <(./riptide -v 60 -s 71000 -n 1)
	@timeout 5s ./riptide -v 60 -s 131999 | cmp - <(./riptide -v 60 -n 1)
	@echo "Checking playback and keys on SDL dummy devices"
	@export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy; \
		timeout 15s build/controls -w -s 60000; \
		timeout 15s build/controls -w -s 60000 -m; \
		timeout 15s ./riptide -s 131500; \
		SDL_AUDIODRIVER=unavailable timeout 10s ./riptide -n 2 -w 2>&1 | grep -q 'Continuing silently'
	@echo "All checks passed"

check-full: check
	@echo "Rendering the full 60 fps timeline"
	@bytes=$$(timeout 10m ./riptide -v 60 | wc -c); test "$$bytes" -eq $$(($(FRAMES) * $(FRAME_BYTES)))
	@echo "$(FRAMES) frames passed"

.INTERMEDIATE: build/undercurrent.f32 $(CLIPS)
build/undercurrent.f32: riptide | build
	./riptide -a > $@
	@test "$$(wc -c < $@)" -eq $(SOUND_BYTES)

movie: dist/riptide.mp4
# Each eight-bar shot is independently reproducible. Allow rendering a
# single shot at a time, then mux the continuous, sample-accurate score.
build/shot-%.mp4: riptide | build
	./riptide -v 60 -s $* -n 720 | $(FFMPEG) $(RAWVIDEO) -framerate 60 -i pipe:0 \
		-vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" \
		-color_range tv -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
		-c:v libx264 -threads 4 -preset fast -crf 17 -x264-params "aq-mode=3:deblock=-1,-1" \
		-video_track_timescale 60000 $@.tmp.mp4
	mv $@.tmp.mp4 $@

dist/riptide.mp4: riptide build/undercurrent.f32 $(CLIPS) | dist
	@printf "file '%s'\n" $(notdir $(CLIPS)) > build/shots.txt
	$(FFMPEG) -f concat -i build/shots.txt $(RAWAUDIO) -i build/undercurrent.f32 \
		-c:v copy -c:a aac -b:a 256k -movflags +faststart -metadata title="RIPTIDE / 64K" build/movie.mp4
	@test "$$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 build/movie.mp4)" -eq $(FRAMES)
	mv build/movie.mp4 $@

music: dist/undercurrent.flac
dist/undercurrent.flac: build/undercurrent.f32 | dist
	$(FFMPEG) $(RAWAUDIO) -i $< -c:a flac -sample_fmt s32 -metadata title="Undercurrent" -metadata album=RIPTIDE $@

preview: dist/riptide.png
dist/riptide.png: riptide | dist
	for t in $(SCENES); do ./riptide -v 60 -s $$t -n 1; done | \
		$(FFMPEG) $(RAWVIDEO) -i pipe:0 -vf 'scale=480:270:flags=lanczos,tile=3x4:padding=4:margin=4' -frames:v 1 $@

release: dist/riptide-linux-x86_64.tar.xz
# Leave out the online gallery and download link in the unpacked edition.
build/README.md: README.md Makefile | build
	sed '/<!-- repository -->/,/<!-- \/repository -->/d' $< > $@

dist/riptide-linux-x86_64.tar.xz: riptide FILE_ID.DIZ build/README.md Makefile $(SOURCES) tests/controls.s | dist
	tar --owner=0 --group=0 --numeric-owner --mtime=@0 --mode='u+rwX,go+rX,go-w' \
		--transform='s,^build/README.md$$,README.md,;s,^,riptide/,' -cf - $^ | xz -9e -c > $@
	wc -c $@

clean:
	rm -f riptide build/riptide.o build/riptide.dbg build/controls.o build/controls build/undercurrent.f32 build/movie.mp4
	rm -f build/README.md build/shots.txt $(CLIPS) $(addsuffix .tmp.mp4,$(CLIPS))
	rm -f build/figures build/figures.o build/pass-{1,2,3}.webp
