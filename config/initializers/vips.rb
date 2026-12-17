# Staff photos come from Notion, so anyone who can edit the Who's Who database
# chooses the bytes libvips parses. Block the loaders libvips marks as unsafe
# for untrusted input, among them the ImageMagick fallback (magickload) it
# would otherwise use for formats it can't read natively. JPEG, PNG, WebP,
# GIF and HEIF photos still load.
#
# Needs libvips 8.13 or later (heroku-26 ships 8.18). Fail loudly on an older
# one rather than run without the block.
require "vips"

unless Vips.at_least_libvips?(8, 13)
  raise LoadError, "libvips #{Vips.version_string} is too old to block untrusted loaders; 8.13 or later is required"
end

Vips.block_untrusted(true)
