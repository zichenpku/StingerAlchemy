#!/bin/zsh
set -eu
cd "${0:A:h}"
mods="$HOME/Library/Application Support/Steam/steamapps/common/dont_starve/dontstarve_steam.app/Contents/mods"
name=stinger_alchemy
src="$PWD/$name"
dest="$mods/$name"
mode="${1:-update}"
case "$mode" in
  update|--check|--backup-only) ;;
  *) echo "用法：Install.command [--check | --backup-only]"; exit 2 ;;
esac
parts=(modinfo.lua modmain.lua scripts/prefabs/ws_{honey_recomposer,stinger_armor,stinger_gun}.lua)
for id in ws_honey_recomposer ws_stinger_armor ws_stinger_helm ws_stinger_gun; do
  parts+=("anim/$id.zip" "images/inventoryimages/$id.xml" "images/inventoryimages/$id.tex")
done
for item in "${parts[@]}"; do
  [[ -s "$src/$item" ]] || { echo "缺少 $item，请重新解压。"; exit 1; }
done
if [[ ! -d "$mods" ]]; then
  echo "找不到默认 Steam 游戏库。请通过 Steam 打开饥荒单机版本地文件，按 README.md 手动更新。"
  exit 1
fi
function stinger_files_match() {
  local part
  [[ -d "$dest" && ! -L "$dest" ]] || return 1
  for part in "${parts[@]}"; do
    [[ -f "$dest/$part" ]] && /usr/bin/cmp -s "$src/$part" "$dest/$part" || return 1
  done
  return 0
}
function stinger_done() {
  echo "已核对全部 ${#parts} 个 Mod 文件，内容与 0.2.1 一致。请启动饥荒单机版，在 Mods 中启用「蜂刺炼金术」。"
  exit 0
}
if stinger_files_match; then stinger_done; fi
if [[ "$mode" == --check ]]; then echo "游戏目录尚未完整安装 0.2.1。"; exit 1; fi
if [[ -e "$dest" || -L "$dest" ]]; then
  if [[ -L "$dest" || ! -f "$dest/modinfo.lua" || ! -f "$dest/scripts/prefabs/ws_stinger_armor.lua" ]] ||
      ! /usr/bin/grep -q 'Stinger Alchemy' "$dest/modinfo.lua"; then
    echo "同名目录无法识别，请先人工检查 $dest。未作修改。"
    exit 1
  fi
  if [[ -n "$(/usr/bin/find "$dest" -type l -print -quit)" ]]; then
    echo "同名目录含符号链接，请先人工检查。未作修改。"; exit 1
  fi
  /bin/mkdir -p "$PWD/Backups"
  backup="$PWD/Backups/installed/$name"
  if [[ ! -d "$backup" ]] || ! /usr/bin/diff -qr "$dest" "$backup" >/dev/null; then
    if [[ -e "$backup" || -L "$backup" ]]; then
      backup="$(/usr/bin/mktemp -d "$PWD/Backups/installed-XXXXXX")/$name"
    fi
    /usr/bin/ditto --norsrc --noextattr "$dest" "$backup"
    /usr/bin/diff -qr "$dest" "$backup" || { echo "备份未通过校验，已停止。"; exit 1; }
  fi
  echo "旧版备份已校验，位置为 $backup"
else
  echo "未检测到旧版。"
fi
if [[ "$mode" == --backup-only ]]; then exit 0; fi
echo "请先退出游戏。以下复制由你在 Finder 中完成。"
echo "1. 在来源窗口选中整个 $name 文件夹，按 ⌘C。"
echo "2. 切换到 mods 窗口，按 ⌘V。如出现同名提示，确认是已备份的旧版后选 Replace（替换）。"
echo "来源  $src"
echo "目标  $mods"
/usr/bin/open "$mods" || true
/usr/bin/open -R "$src" || true
echo "正在等待复制，最多 120 秒。复制后也可再次运行本脚本核对。"
for i in {1..120}; do
  if stinger_files_match; then stinger_done; fi
  /bin/sleep 1
done
echo "尚未核对到全部文件。复制完成后请重新运行本脚本。"
exit 1
