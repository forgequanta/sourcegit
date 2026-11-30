# build

> [!WARNING]
> Most files under the `build` folder are used for `GitHub Action` only, **NOT** for end users.
> The `build.loong64.sh` script below is the exception: it builds and packages SourceGit locally on LoongArch64.

## How to build this project manually

1. Make sure [.NET SDK 10](https://dotnet.microsoft.com/en-us/download) is installed on your machine.
2. Clone this project
3. Run the follow command under the project root dir
```sh
dotnet publish -c Release -r $RUNTIME_IDENTIFIER -o $DESTINATION_FOLDER src/SourceGit.csproj
```
> [!NOTE]
> Please replace the `$RUNTIME_IDENTIFIER` with one of `win-x64`,`win-arm64`,`linux-x64`,`linux-arm64`,`osx-x64`,`osx-arm64`, and replace the `$DESTINATION_FOLDER` with the real path that will store the output executable files.

## LoongArch64 (loong64) local build

The loong64 port targets the **new-world LoongArch ABI** (`linux-loongarch64`, glibc with `GLIBC_2.36+`) and uses the community .NET SDK **10.0.100** from
[loongson-community/dotnet-unofficial-build](https://github.com/loongson-community/dotnet-unofficial-build/releases).

> [!IMPORTANT]
> Do not mix ABIs. The official 10.0.115 package on loongnix.cn is built for the old-world ABI (`/lib64/ld.so.1`, `GLIBC_2.27`). It can run old-world native libraries from the loongnix NuGet feed, but cannot load the new-world `libSkiaSharp.so`/`libHarfBuzzSharp.so` from nuget.org. This port consistently uses the new-world SDK and nuget.org native assets.

NativeAOT is not available for `linux-loongarch64`, so the script disables AOT and produces a self-contained publication instead.

On LoongArch64, SourceGit uses Avalonia's **GLX → Software** renderer and the **system window frame** by default. On Loongnix 25 the custom frameless window makes large maximized windows repaint very slowly with LoongGPU; the system frame restores normal hover/scroll speed. Set `SOURCEGIT_USE_CUSTOM_WINDOW_FRAME=1` to opt out of the system frame, or `SOURCEGIT_RENDER_MODE=software` / `SOURCEGIT_SOFTWARE_RENDERING=1` to force the CPU renderer for troubleshooting.

Prerequisites on Loongnix 25 / Debian loong64:

```sh
sudo apt-get install -y git desktop-file-utils dpkg-dev
```

Build and package:

```sh
# If dotnet is not on PATH, set DOTNET=/opt/dotnet/dotnet
./build/scripts/build.loong64.sh
RUNTIME=linux-loongarch64 ./build/scripts/package.linux.sh
sudo dpkg -i build/sourcegit_$(cat VERSION)-1_loong64.deb
```

The resulting package installs the application to `/opt/sourcegit`, creates `/usr/bin/sourcegit` and a desktop entry.
