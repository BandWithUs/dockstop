cask "dockstop" do
  version "0.2.1"
  sha256 "811c9df64a8f46ddb7316a52aca699477159032c112847ceb29a6780ef72df99"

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
