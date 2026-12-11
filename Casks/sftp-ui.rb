cask "sftp-ui" do
  # version/sha256 由 script/sync.sh 依据 oroiteS/sftp-ui 最新 Release 自动更新
  version "0.1.0"
  sha256 "5a7fd24e9f0b6f517d1260bb02dfc0ad6d53a46429dcc67ee59b34a752ac5cb1"

  url "https://github.com/oroiteS/sftp-ui/releases/download/v#{version}/SFTPUI-#{version}.dmg"
  name "SFTP UI"
  desc "Native dual-pane SFTP client for macOS with SSH config and diff sync"
  homepage "https://github.com/oroiteS/sftp-ui"

  # 要求 macOS 15 Sequoia 及以上版本（Universal 通用包：Apple Silicon + Intel）
  depends_on macos: :sequoia

  livecheck do
    url :url
    strategy :github_latest
  end

  app "SFTPUI.app"

  uninstall quit: "com.sftpui.app"

  # 只做 ad-hoc 签名、未公证：brew 装完首次打开会被 Gatekeeper 拦下并提示「已损坏」。
  # 内置 sftp-core 引擎位于 Contents/Helpers/，-dr 递归一次即可一并处理。
  caveats <<~EOS
    SFTP UI 未经过 Apple 公证，安装后首次打开前需要执行一次：

      xattr -dr com.apple.quarantine /Applications/SFTPUI.app

    否则系统会提示「已损坏」，不允许打开。
  EOS

  zap trash: [
    "~/Library/Application Support/SFTPUI",
    "~/Library/Caches/com.sftpui.app",
    "~/Library/Logs/SFTPUI",
    "~/Library/Preferences/com.sftpui.app.plist",
    "~/Library/Saved Application State/com.sftpui.app.savedState",
  ]
end
