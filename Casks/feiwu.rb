cask "feiwu" do
  # version/sha256 由 script/sync.sh 依据 oroiteS/quark-downloader 最新 Release 自动更新
  version "0.2.0"
  sha256 "6ea6a5ab31fd92296446469275dc002b57b1f62f689dfa8357fce4bba5a7a8a8"

  url "https://github.com/oroiteS/quark-downloader/releases/download/v#{version}/feiwu-macos.dmg"
  name "飞舞"
  desc "夸克网盘下载器"
  homepage "https://github.com/oroiteS/quark-downloader"

  # 不声明 auto_updates：上游无自更新机制，如实以保证 brew upgrade 可达
  depends_on macos: :big_sur
  depends_on arch: :arm64

  livecheck do
    url :url
    strategy :github_latest
  end

  app "feiwu.app"

  uninstall quit: "com.oroites.feiwu"

  # 只做 ad-hoc 签名、未公证：brew 装完首次打开会被 Gatekeeper 拦下并提示「已损坏」。
  caveats <<~EOS
    飞舞未经过 Apple 公证，安装后首次打开前需要执行一次：

      xattr -dr com.apple.quarantine /Applications/feiwu.app

    否则系统会提示「已损坏」，不允许打开。
  EOS

  # 数据目录：Rust 版默认位于 ~/.config/feiwu；同时保留旧版 Go/Wails 残留清理
  zap trash: [
    "~/.config/feiwu",
    "~/Library/Application Support/feiwu",
    "~/Library/WebKit/com.feiwu.downloader",
  ]
end
