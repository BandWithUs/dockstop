cask "dockstop" do
  # Replace every REPLACE_WITH_* value after maintainer approval.
  version "REPLACE_WITH_VERSION"
  sha256 "REPLACE_WITH_SHA256"

  url "https://github.com/REPLACE_WITH_OWNER/REPLACE_WITH_RELEASE_REPO/releases/download/v#{version}/DockStop-#{version}-arm64.zip"
  name "DockStop"
  desc "Keep the bottom Dock on a chosen display"
  homepage "https://github.com/REPLACE_WITH_OWNER/REPLACE_WITH_RELEASE_REPO"

  depends_on arch: :arm64, macos: :ventura

  app "DockStop.app"

  uninstall quit: "app.dockstop.community"

  caveats <<~EOS
    Open DockStop and grant the installed copy Accessibility access in System
    Settings to enable Dock hover filtering. Login launch is opt-in in DockStop.
  EOS
end
