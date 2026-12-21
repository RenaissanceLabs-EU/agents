#!/bin/bash
set -eu
src="$1"
app="$2"
fw="$app/Contents/Frameworks"
res="$app/Contents/Resources"
mkdir -p "$fw"
cp "$src/renaissance" "$app/Contents/MacOS/renaissance"
cp -R "$src/_internal/" "$fw/"
for asset in agents.pyz base_library.zip; do
 mv "$fw/$asset" "$res/"
 ln -s "../Resources/$asset" "$fw/$asset"
done
mv "$fw"/python3.* "$res/"
for so in "$res"/python3.*/lib-dynload/*.so; do
 name=$(basename "$so").dylib
 mv "$so" "$fw/$name"
 ln -s "../../../Frameworks/$name" "$so"
 if otool -l "$fw/$name" | grep -q 'path @loader_path/../.. '; then
  install_name_tool -rpath '@loader_path/../..' '@loader_path' "$fw/$name" 2>/dev/null
 fi
done
ln -s "../Resources/$(basename "$res"/python3.*)" "$fw/$(basename "$res"/python3.*)"
if [[ -d "$fw/Python.framework" ]]; then codesign --force -s - --options runtime "$fw/Python.framework"; fi
for lib in "$fw"/*.dylib; do codesign --force -s - --options runtime "$lib" 2>/dev/null; done
