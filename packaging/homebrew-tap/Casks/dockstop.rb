cask "dockstop" do
  version "0.2.0"
  sha256 "3ffda6d192b593d64e6b0f18f60aef768cbca190ba6e21657143cc3fbd28aeb2"

  url "https://github.com/BandWithUs/dockstop/releases/download/v#{version}/DockStop-#{version}-arm64.zip"
  name "DockStop"
  desc "Keep the bottom Dock on a chosen display"
  homepage "https://dockstop.app/"

  depends_on arch: :arm64, macos: :ventura

  app "DockStop.app"

  uninstall quit: "app.dockstop.community"

  caveats <<~EOS
    Both editions install as /Applications/DockStop.app. Quit and remove the
    App Store edition from /Applications before installing with Homebrew.
    To switch to the App Store, quit DockStop and uninstall this cask first
    so the Homebrew edition is removed from /Applications.

    To enable Dock hover filtering, grant the installed copy access in System
    Settings → Privacy & Security → Accessibility (or Device Control and Data
    Access). Start at login is opt-in.
  EOS
end
