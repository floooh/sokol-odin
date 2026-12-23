#!/usr/bin/env bash
# Builds Sokol's native libraries for Android from c/.
# Usage: ODIN_ANDROID_NDK=<ndk> ./build_clibs_android.sh [abi ...]
#   abi: arm64-v8a and/or x86_64 (default: both)
#   ANDROID_API: minimum API level, default 29
# Builds debug and release GL (GLES3) variants for each ABI.
set -e

ndk="${ODIN_ANDROID_NDK:?Set ODIN_ANDROID_NDK to the Android NDK folder}"
api="${ANDROID_API:-29}"
abis="${@:-arm64-v8a x86_64}"

case "$(uname -s)" in
Darwin) host=darwin-x86_64 ;;
Linux) host=linux-x86_64 ;;
*MINGW*|*MSYS*|*CYGWIN*) host=windows-x86_64 ;;
*)
	echo "Unsupported OS: $(uname -s)" >&2
	exit 1
	;;
esac

toolchain="$ndk/toolchains/llvm/prebuilt/$host"
ar="$toolchain/bin/llvm-ar"

build_lib() {
	cfg=$1
	abi=$2
	src=$3
	dst=$4
	case "$abi" in
	arm64-v8a)
		target=aarch64-linux-android
		;;
	x86_64)
		target=x86_64-linux-android
		;;
	*)
		echo "Unsupported ABI: $abi" >&2
		exit 1
		;;
	esac
	cc="$toolchain/bin/$target$api-clang"
	if [ ! -x "$cc" ]; then
		echo "No NDK compiler at $cc. Set ODIN_ANDROID_NDK to an installed NDK." >&2
		exit 1
	fi
	echo $dst
	if [ "$cfg" = debug ]; then
		"$cc" -c -g -fPIC -DIMPL -DSOKOL_GLES3 c/$src.c -o $src.o
	else
		"$cc" -c -O2 -fPIC -DNDEBUG -DIMPL -DSOKOL_GLES3 c/$src.c -o $src.o
	fi
	"$ar" rcs $dst.a $src.o
}

libs="sokol_log sokol_gfx sokol_app sokol_glue sokol_time sokol_audio sokol_debugtext sokol_shape sokol_gl sokol_framebuffer sokol_letterbox sokol_cmdbuf sokol_fetch"

for abi in $abis; do
	case "$abi" in
	arm64-v8a) arch=arm64 ;;
	x86_64) arch=x64 ;;
	*) echo "Unsupported ABI: $abi" >&2; exit 1 ;;
	esac
	for cfg in debug release; do
		for src in $libs; do
			mod=${src#sokol_}
			build_lib $cfg $abi $src $mod/${src}_android_${arch}_gl_${cfg}
		done
	done
done

rm -f *.o
