# The logo of the package, run from the package root. The drawing is cap.svg:
# a drinking cap with one bottle per group, A and B, whose tubes meet in the
# posterior of their difference. cap.png is cap.svg exported at 1680 x 1200
# with a transparent background; export it again after editing the drawing.

library(hexSticker)
library(showtext)

font_add_google("Fira Sans", "fira")
showtext_auto()

sticker(
  subplot = "data-raw/logo/cap.png",
  s_x = 1, s_y = 1.17, s_width = 0.72,
  package = "best2",
  p_y = 0.5, p_size = 24, p_color = "#25366B",
  p_family = "fira", p_fontface = "bold",
  h_fill = "#E8B549", h_color = "#25366B", h_size = 1.6,
  filename = "man/figures/logo.png", dpi = 300
)

# The icons of the documentation site, in pkgdown/favicon/.
pkgdown::build_favicons(overwrite = TRUE)
