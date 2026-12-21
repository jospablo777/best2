# The Palmer penguins with the nest of each bird. The data are in base R from
# version 4.5 on (datasets::penguins, with the nests in datasets::penguins_raw);
# best2 keeps a copy so that its tutorial runs from R 4.2. The data are under
# CC0 (Horst, Hill & Gorman, 2020) and come from Gorman, Williams & Fraser
# (2014). Run with R 4.5 or later.
stopifnot(getRversion() >= "4.5.0")
p <- datasets::penguins
raw <- datasets::penguins_raw
stopifnot(identical(as.numeric(p$body_mass), raw$`Body Mass (g)`))

# "N12A1" is the first adult of nest 12. Nest numbers start again each season
# and on each island.
nest <- sub("A[0-9]+$", "", raw$`Individual ID`)
palmer_penguins <- tibble::tibble(
  species = p$species,
  island = p$island,
  sex = p$sex,
  body_mass = p$body_mass,
  flipper_len = p$flipper_len,
  bill_len = p$bill_len,
  bill_dep = p$bill_dep,
  year = p$year,
  nest = paste(p$year, p$island, nest)
)
stopifnot(all(table(palmer_penguins$nest) == 2))
usethis::use_data(palmer_penguins, overwrite = TRUE)
