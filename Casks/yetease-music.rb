cask "yetease-music" do
  # 首次发布通用 DMG 后，script/sync.sh 会自动填入版本与校验和。
  version "0.2.17"
  sha256 "e0a166ca9ba88b526cdbacea1b9204c7c2b1cdd082c8f15bc3d6a571949c845f"

  url "https://github.com/oroiteS/YetEaseMusic/releases/download/v#{version}/yetease-music-#{version}-macos-universal.dmg"
  name "YetEase Music"
  desc "基于 Rust 和 Flutter 的第三方网易云音乐客户端"
  homepage "https://github.com/oroiteS/YetEaseMusic"

  depends_on macos: :monterey

  livecheck do
    url :url
    strategy :github_latest
  end

  app "YetEase Music.app"

  uninstall quit: "io.github.gloridust.yetease"

  caveats <<~EOS
    YetEase Music 未经过 Apple 公证。确认安装包来源可信后，首次打开前执行一次

      xattr -dr com.apple.quarantine "/Applications/YetEase Music.app"
  EOS

  zap trash: [
    "~/Library/Application Support/io.github.Gloridust.YetEaseMusic",
    "~/Library/Caches/io.github.Gloridust.YetEaseMusic",
    "~/Library/Preferences/io.github.gloridust.yetease.plist",
    "~/Library/Saved Application State/io.github.gloridust.yetease.savedState",
  ]
end
