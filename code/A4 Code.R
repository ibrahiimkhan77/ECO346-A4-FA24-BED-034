# ECO346 Assignment 4: foreign remittances across Pakistan's districts
# Registration: FA24-BED-034
# Set the working directory to your repository folder before running
# Packages: install.packages(c("sf", "dplyr", "ggplot2", "classInt", "patchwork", "svglite"))

library(sf)
library(dplyr)
library(ggplot2)
library(classInt)
library(patchwork)

dir.create("figures", showWarnings = FALSE)

base_url <- "https://raw.githubusercontent.com/rafi-amiruddin/DVTE/main/data/"

# All data are read directly from the course repository
districts  <- read_sf(paste0(base_url, "geo/pak_districts_pslm2019.gpkg"))
households <- read.csv(paste0(base_url, "pslm_hh_subset.csv"))
codes      <- read.csv(paste0(base_url, "geo/pslm2019_district_codes.csv"))

province_names <- c("Khyber Pakhtunkhwa", "Punjab", "Sindh", "Balochistan")

# Households with a missing remittance value are left out of every share
households$receives <- as.numeric(households$hh_inc_remit_for > 0)

weighted_share <- function(receives, weight) {
  keep <- !is.na(receives)
  100 * sum(weight[keep] * receives[keep]) / sum(weight[keep])
}

# ---- Question 1: district shares and the join ----------------------------
shares <- households |>
  group_by(dist_code) |>
  summarise(
    share        = weighted_share(receives, hhweight),
    n_households = n(),
    n_valid      = sum(!is.na(receives)),
    n_receiving  = sum(receives, na.rm = TRUE),
    # Kish effective sample size, used in Question 5
    n_effective  = sum(hhweight[!is.na(receives)])^2 /
                   sum(hhweight[!is.na(receives)]^2)
  )

map_data <- left_join(districts, shares, by = "dist_code")
surveyed <- filter(map_data, !is.na(share))

cat("Q1 map units with a value:", nrow(surveyed), "of", nrow(map_data), "\n")
cat("Q1 districts with fewer than 50 households:", sum(shares$n_households < 50), "\n")
cat("Q1 districts with a share of exactly zero:", sum(shares$share == 0), "\n")

# ---- Question 2: classification ------------------------------------------
quantile_breaks <- classIntervals(surveyed$share, n = 5, style = "quantile")$brks
fisher_breaks   <- classIntervals(surveyed$share, n = 5, style = "fisher")$brks
cat("Q2 quantile breaks:", round(quantile_breaks, 2), "\n")
cat("Q2 Fisher-Jenks breaks:", round(fisher_breaks, 2), "\n")

own_labels <- c("0 (no sampled household)", "above 0 to 2", "above 2 to 5",
                "above 5 to 10", "above 10 to 20", "above 20")

# Right-closed classes, so exactly zero forms its own class
own_class <- function(share) {
  cut(share, breaks = c(-Inf, 0, 2, 5, 10, 20, Inf), labels = own_labels)
}

fisher_labels <- sprintf("%d: %.2f to %.2f", 1:5, fisher_breaks[1:5], fisher_breaks[2:6])

map_data$own    <- own_class(map_data$share)
map_data$fisher <- cut(map_data$share, breaks = fisher_breaks,
                       labels = fisher_labels, include.lowest = TRUE)

cat("Q2 own classification, districts per class:\n")
print(table(map_data$own))
cat("Q2 Fisher-Jenks, districts per class:\n")
print(table(map_data$fisher))

# Albers equal-area projection centred on Pakistan
pak_crs <- "+proj=aea +lat_1=26 +lat_2=35 +lat_0=30 +lon_0=70 +datum=WGS84 +units=m"
projection_note <- "Projection: Albers equal-area conic (standard parallels 26 degrees N and 35 degrees N, central meridian 70 degrees E)."
source_note <- "Source: PSLM 2019-20 household file (survey-weighted)."

map_data <- st_transform(map_data, pak_crs)
small_points <- st_point_on_surface(st_geometry(filter(map_data, n_households < 50)))
small_points <- st_sf(marker = "Fewer than 50 households", geometry = small_points)

palette_five <- c("#c7e9b4", "#7fcdbb", "#41b6c4", "#2c7fb8", "#253494")
own_colours  <- setNames(c("#ffffe5", palette_five), own_labels)
fj_colours   <- setNames(palette_five, fisher_labels)
grey_colour  <- "#b3b3b3"

map_theme <- theme_void(base_size = 11) +
  theme(plot.title = element_text(face = "bold", size = 11),
        legend.position = "bottom",
        plot.background = element_rect(fill = "white", colour = NA))

district_map <- function(data, variable, colours, title, markers = TRUE) {
  p <- ggplot(data) +
    geom_sf(aes(fill = .data[[variable]]), colour = "grey30", linewidth = 0.15,
            show.legend = TRUE) +
    scale_fill_manual(values = colours, drop = FALSE, na.value = grey_colour,
                      name = "Households receiving foreign remittances (%)",
                      labels = function(x) ifelse(is.na(x), "not surveyed", x),
                      limits = c(names(colours), NA)) +
    guides(fill = guide_legend(nrow = 3, title.position = "top")) +
    labs(title = title) +
    map_theme
  if (markers) {
    p <- p +
      geom_sf(data = small_points, aes(shape = marker), size = 2, stroke = 0.9) +
      scale_shape_manual(values = c("Fewer than 50 households" = 4), name = NULL)
  }
  p
}

map_own <- district_map(map_data, "own", own_colours,
                        "A. Own classes (zero kept separate)")
map_fj  <- district_map(map_data, "fisher", fj_colours,
                        "B. Fisher-Jenks, five classes")

figure1 <- (map_own | map_fj) +
  plot_annotation(
    title = "Households receiving foreign remittances by district, Pakistan, PSLM 2019-20",
    caption = paste(source_note, projection_note, sep = "\n"),
    theme = theme(plot.title = element_text(face = "bold", size = 14)))
ggsave("figures/q2_district_classifications.svg", figure1, width = 13, height = 8, bg = "white")

# ---- Question 3: province against district -------------------------------
# pslm_prov lives in the map file; Islamabad is already coded with Punjab
households$pslm_prov <- districts$pslm_prov[match(households$dist_code, districts$dist_code)]

province_shares <- households |>
  group_by(pslm_prov) |>
  summarise(share = weighted_share(receives, hhweight))
province_shares$province <- province_names[province_shares$pslm_prov]
cat("Q3 provincial shares (%):\n")
print(data.frame(province = province_shares$province,
                 share = sprintf("%.1f", province_shares$share)))

province_map <- map_data |>
  group_by(pslm_prov) |>
  summarise() |>
  left_join(province_shares, by = "pslm_prov")
province_map$own <- own_class(province_map$share)

labels_data <- st_point_on_surface(filter(province_map, !is.na(share)))
labels_data$label <- sprintf("%s\n%.1f%%", labels_data$province, labels_data$share)

panel_district <- district_map(map_data, "own", own_colours, "A. Districts", markers = FALSE)
panel_province <- district_map(province_map, "own", own_colours, "B. Provinces", markers = FALSE) +
  geom_sf_label(data = labels_data, aes(label = label), size = 4, fontface = "bold",
                colour = "white", fill = "#e6005c",
                nudge_x = ifelse(labels_data$province == "Khyber Pakhtunkhwa", -450000, 0))

figure2 <- (panel_district | panel_province) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Households receiving foreign remittances: district vs province, Pakistan, PSLM 2019-20",
    caption = paste(source_note, "Islamabad is grouped with Punjab in panel B.", "\n", projection_note),
    theme = theme(plot.title = element_text(face = "bold", size = 15, colour = "#e6005c"),
                  plot.caption = element_text(colour = "#253494"))) &
  theme(legend.position = "bottom",
        plot.title = element_text(face = "bold", colour = "#e6005c"),
        legend.title = element_text(face = "bold", colour = "#253494"),
        legend.text = element_text(colour = "#253494"))
ggsave("figures/q3_province_vs_district.svg", figure2, width = 13, height = 8, bg = "white")

# ---- Question 4: focus district ------------------------------------------
N <- 34
k <- ((N - 1) %% 126) + 1
focus_code <- codes$dist_code[k]
focus <- st_drop_geometry(filter(map_data, dist_code == focus_code))
cat("Q4 focus district:", focus$district,
    "| share:", round(focus$share, 2),
    "| households:", focus$n_households,
    "| with a value:", focus$n_valid,
    "| receiving:", focus$n_receiving,
    "| Fisher-Jenks class:", as.integer(focus$fisher), "\n")

# ---- Question 5: redesign ------------------------------------------------
# 95% Wilson interval using the effective sample size. It ignores clustering
# within sampling units, so the true uncertainty is larger.
dots <- st_drop_geometry(surveyed)
z <- 1.96
p <- dots$share / 100
n <- dots$n_effective
centre <- (p + z^2 / (2 * n)) / (1 + z^2 / n)
half   <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / (1 + z^2 / n)
dots$low  <- 100 * pmax(centre - half, 0)
dots$high <- 100 * pmin(centre + half, 1)
dots$province_name <- factor(province_names[dots$pslm_prov], levels = province_names)
dots$sample <- ifelse(dots$n_households < 50, "Fewer than 50 households", "50 or more households")
dots$is_focus <- dots$dist_code == focus_code

dot_panel <- function(name) {
  d <- filter(dots, province_name == name) |> arrange(share, desc(n_households))
  d$label <- sprintf("%s (%d)", d$district, d$n_households)
  d$label <- factor(d$label, levels = d$label)
  province_value <- province_shares$share[province_shares$province == name]

  ggplot(d, aes(y = label)) +
    geom_vline(xintercept = province_value, linetype = "dashed", colour = "grey50") +
    geom_segment(aes(x = low, xend = high, yend = label, colour = is_focus), linewidth = 0.7) +
    geom_point(aes(x = share, shape = sample, colour = is_focus), size = 2.2, fill = "white",
               show.legend = TRUE) +
    scale_colour_manual(values = c("FALSE" = "#2c7fb8", "TRUE" = "#d7301f"), guide = "none") +
    scale_shape_manual(values = c("50 or more households" = 16, "Fewer than 50 households" = 21),
                       limits = c("50 or more households", "Fewer than 50 households"), name = NULL) +
    scale_x_continuous(limits = c(0, 60), breaks = seq(0, 60, 10)) +
    labs(title = sprintf("%s (%.1f%%)", name, province_value),
         x = "Households receiving (%)", y = NULL) +
    theme_minimal(base_size = 10) +
    theme(panel.grid.major.y = element_blank(), plot.title = element_text(face = "bold"))
}

figure3 <- wrap_plots(lapply(province_names, dot_panel), nrow = 1) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Foreign remittance receipt by district with sampling uncertainty, Pakistan, PSLM 2019-20",
    subtitle = "Dot = weighted share; line = approximate 95% interval; (number) = households in file; dashed = province share; red = Bahawalnagar",
    caption = paste(source_note, "Wilson intervals on the Kish effective sample size; clustering is ignored, so true uncertainty is wider."),
    theme = theme(plot.title = element_text(face = "bold", size = 14))) &
  theme(legend.position = "bottom")
ggsave("figures/q5_redesign_dotplot.svg", figure3, width = 16, height = 10, bg = "white")

# Extra checks for Question 5
cat("Zero-share districts:", sum(dots$share == 0),
    "| their highest upper bound:", round(max(dots$high[dots$share == 0]), 1), "\n")
print(dots |> filter(share == 0) |> arrange(desc(high)) |> select(district, n_households, high) |> head(3))
print(dots |> filter(dist_code == focus_code) |> select(district, share, low, high))