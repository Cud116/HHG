name: build-dylib
on: [push, workflow_dispatch]
jobs:
  build:
    runs-on: macos-14
    steps:
      - uses: actions/checkout@v4
      - name: Compile
        run: |
          set -e
          SDK=$(xcrun --sdk iphoneos --show-sdk-path)
          echo "SDK: $SDK"
          xcrun -sdk iphoneos clang -arch arm64 \
            -miphoneos-version-min=15.0 \
            -isysroot "$SDK" \
            -framework Foundation \
            -dynamiclib CNImGui.m \
            -o CNImGui.dylib \
            -install_name @executable_path/Frameworks/CNImGui.dylib
          ls -l CNImGui.dylib
          file CNImGui.dylib
      - uses: actions/upload-artifact@v4
        with:
          name: CNImGui
          path: CNImGui.dylib
