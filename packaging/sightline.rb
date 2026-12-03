# Homebrew cask template (D23). Submit to homebrew/homebrew-cask once a notarized
# release exists, or host in a tap (thom-preemptive/homebrew-tap).
cask "sightline" do
  version "0.1.0"
  sha256 "REPLACE_WITH_SHA256_OF_DMG"

  url "https://github.com/thom-preemptive/sightline/releases/download/v#{version}/Sightline-#{version}.dmg"
  name "Sightline"
  desc "Voice-paced teleprompter that sits under your webcam"
  homepage "https://github.com/thom-preemptive/sightline"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on macos: ">= :tahoe"

  app "Sightline.app"

  zap trash: [
    "~/Library/Preferences/tech.preemptive.sightline.plist",
    "~/Library/Application Support/tech.preemptive.sightline",
  ]
end
