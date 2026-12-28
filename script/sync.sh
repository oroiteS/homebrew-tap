#!/usr/bin/env bash
# 读取各上游仓库中含对应安装包的最新正式 Release,自动更新对应 cask 的 version/sha256 并提交。
# 新增应用:Casks/ 加 cask 文件,并在 UPSTREAM、ASSET_PREFIX、ASSET_TEMPLATE
# (universal 单文件资产用)三个映射里按需各加一行。
set -euo pipefail

declare -A UPSTREAM=(
  [todolite]="oroiteS/todo"
  [feiwu]="oroiteS/quark-downloader"
  [openwithpanel]="oroiteS/openwithpanel"
  [sftp-ui]="oroiteS/sftp-ui"
  [yetease-music]="oroiteS/YetEaseMusic"
)
declare -A ASSET_PREFIX=(
  [todolite]="TodoLite"   # 资产命名:TodoLite_<版本>_aarch64.dmg / _x64.dmg
)
# universal 单文件资产(单 sha256):ASSET_TEMPLATE 里写完整资产名模板。
declare -A ASSET_TEMPLATE=(
  [feiwu]="feiwu-v{version}-macos-universal.dmg"
  [openwithpanel]="OpenWithPanel-{version}.dmg"
  [sftp-ui]="SFTPUI-{version}.dmg"
  [yetease-music]="yetease-music-{version}-macos-universal.dmg"
)

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

# 从同一份响应中选出最新的完整正式版，缺少任一架构时继续向前查找。
select_release() {
  jq -r --arg template "$1" --arg prefix "$2" '
    def asset($name): first(.assets[] | select(.name == $name) | (.digest // "-"));
    first(
      map(select(.draft != true and .prerelease != true))
      | reverse | sort_by(.published_at) | reverse[]
      | .tag_name as $tag
      | ($tag | ltrimstr("v")) as $v
      | if $template != "" then
          ($template | split("{version}") | join($v)) as $name
          | asset($name) as $sha
          | [$tag, $name, $sha]
        else
          ($prefix + "_" + $v) as $base
          | ($base + "_aarch64.dmg") as $arm
          | ($base + "_x64.dmg") as $intel
          | asset($arm) as $a | asset($intel) as $i
          | [$tag, $arm, $a, $intel, $i]
        end
    ) | @tsv'
}

# 仅旧资产无摘要时下载计算。pipefail 保证下载失败不会产生空文件的摘要。
asset_sha() {
  if [[ $3 == "-" ]]; then
    curl -fsSL "https://github.com/$repo/releases/download/$1/$2" | shasum -a 256 | awk '{print $1}'
  elif [[ $3 =~ ^sha256:([0-9a-f]{64})$ ]]; then
    printf '%s\n' "${BASH_REMATCH[1]}"
  else
    return 1
  fi
}

changed=0
for token in "${!UPSTREAM[@]}"; do
  repo="${UPSTREAM[$token]}"
  file="Casks/$token.rb"
  [[ -f $file ]] || { echo "::warning::$file 不存在,跳过 $token"; continue; }

  template=${ASSET_TEMPLATE[$token]:-}
  if ! releases=$(gh api "repos/$repo/releases?per_page=20"); then
    echo "::warning::$repo 获取发布列表失败,跳过 $token"
    continue
  fi
  if ! selected=$(select_release "$template" "${ASSET_PREFIX[$token]:-}" <<< "$releases") || [[ -z $selected ]]; then
    echo "::warning::$repo 最近 20 次发布中没有匹配的完整正式版,跳过 $token"
    continue
  fi
  IFS=$'\t' read -r tag asset digest intel_asset intel_digest <<< "$selected"
  version=${tag#v}
  if ! sha=$(asset_sha "$tag" "$asset" "$digest"); then
    echo "::warning::$repo 无法获取 $asset 校验和,跳过 $token"
    continue
  fi

  if [[ -n $template ]]; then
    # 只有版本和校验和都对得上才算「无需更新」:同一个版本被重新打包、或 cask 是
    # 手工放过(本地构建的 sha)时,只比版本号会漏掉 sha256 漂移,用户安装就会
    # checksum mismatch
    if grep -q "version \"$version\"" "$file" && grep -q "sha256 \"$sha\"" "$file"; then
      echo "$token: 已是 $version,校验和一致,无需更新"
      continue
    fi

    sed -i.bak \
      -e "s/^  version \".*\"$/  version \"$version\"/" \
      -e "s/^  sha256 \"[0-9a-f]*\"$/  sha256 \"$sha\"/" \
      "$file"
    rm -f "$file.bak"

    git add "$file"
    git commit -q -m "bump $token to $version"
    echo "$token: $version (universal=$sha)"
    changed=1
    continue
  fi

  arm=$sha
  if ! intel=$(asset_sha "$tag" "$intel_asset" "$intel_digest"); then
    echo "::warning::$repo 无法获取 $intel_asset 校验和,跳过 $token"
    continue
  fi

  # 同 universal 分支:版本和两个校验和全都一致才跳过,避免 sha256 漂移被漏掉
  if grep -q "version \"$version\"" "$file" \
    && grep -q "sha256 arm:   \"$arm\"" "$file" \
    && grep -q "intel: \"$intel\"" "$file"; then
    echo "$token: 已是 $version,校验和一致,无需更新"
    continue
  fi

  sed -i.bak \
    -e "s/^  version \".*\"$/  version \"$version\"/" \
    -e "s/sha256 arm:   \"[0-9a-f]*\"/sha256 arm:   \"$arm\"/" \
    -e "s/^         intel: \"[0-9a-f]*\"$/         intel: \"$intel\"/" \
    "$file"
  rm -f "$file.bak"

  git add "$file"
  git commit -q -m "bump $token to $version"
  echo "$token: $version (arm=$arm intel=$intel)"
  changed=1
done

[[ $changed == 1 ]] && git push
echo "sync done"
