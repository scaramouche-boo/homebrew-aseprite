# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

class Aseprite < Formula
  desc "Animated sprite editor and pixel art tool, built from source for personal use"
  homepage "https://www.aseprite.org/"
  url "https://github.com/aseprite/aseprite/releases/download/v1.3.18.7/Aseprite-v1.3.18.7-Source.zip"
  sha256 "51942914c0d714a840e9e4c69a88e5455b83c15c32005f811263773fda620618"
  license :cannot_represent # https://github.com/aseprite/aseprite/blob/main/EULA.txt

  # The EULA forbids sharing compiled copies: never add a `bottle` block or upload a build.

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i) # stable only: betas are not always marked as such
    strategy :github_releases
  end

  depends_on "cmake" => :build
  depends_on "ninja" => :build
  depends_on arch: :arm64
  depends_on :macos

  # The version Aseprite asks for in laf/misc/skia-tag.txt. update.sh keeps it in step.
  resource "skia" do
    url "https://github.com/aseprite/skia/releases/download/m124-08a5439a6b/Skia-macOS-Release-arm64.zip"
    sha256 "22663000967fc2c3f1a78190082228474955de02ffd13a352b39a48b204dac9a"
  end

  def install
    skia = buildpath/"skia-prebuilt"
    resource("skia").stage { skia.install Dir["*"] }
    wanted = (buildpath/"laf/misc/skia-tag.txt").read.strip
    odie "Aseprite now wants Skia #{wanted}: run update.sh" unless resource("skia").url.include?("/#{wanted}/")

    library = skia/"out/Release-arm64"
    system "cmake", "-S", ".", "-B", "build", "-G", "Ninja",
                    "-DCMAKE_BUILD_TYPE=Release",
                    "-DCMAKE_OSX_ARCHITECTURES=arm64",
                    "-DLAF_BACKEND=skia",
                    "-DSKIA_DIR=#{skia}",
                    "-DSKIA_LIBRARY_DIR=#{library}",
                    "-DSKIA_LIBRARY=#{library}/libskia.a",
                    "-DPNG_ARM_NEON:STRING=on",
                    "-DENABLE_UPDATER=OFF",
                    "-DENABLE_CCACHE=OFF"
    system "cmake", "--build", "build", "--target", "aseprite"

    # The official app also carries these two things; the source build leaves them out.
    app = buildpath/"build/bin/Aseprite.app"
    cp "build/bin/icudtl.dat", app/"Contents/MacOS"
    sizes = [16, 32, 128, 256]
    { "ase" => "Aseprite", "doc" => "Document", "ext" => "Extension" }.each do |from, to|
      iconset = buildpath/"#{to}.iconset"
      iconset.mkpath
      sizes.each do |size|
        { size => "", size * 2 => "@2x" }.each do |pixels, suffix|
          png = buildpath/"data/icons/#{from}#{pixels}.png"
          cp png, iconset/"icon_#{size}x#{size}#{suffix}.png" if png.exist?
        end
      end
      system "iconutil", "-c", "icns", iconset, "-o", app/"Contents/Resources/#{to}.icns"
    end

    prefix.install app
    system "codesign", "--force", "--deep", "--sign", "-", prefix/"Aseprite.app"
    bin.write_exec_script prefix/"Aseprite.app/Contents/MacOS/aseprite"
  end

  def caveats
    <<~EOS
      To see it in Applications, once:
        ln -s #{opt_prefix}/Aseprite.app /Applications/Aseprite.app
    EOS
  end

  test do
    # Starting Aseprite here would wait for a screen that the test sandbox does not have.
    assert_match version.to_s, (prefix/"Aseprite.app/Contents/Info.plist").read
  end
end
