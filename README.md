# ECO346 Assignment 4: Foreign Remittances Across Pakistan's Districts

**Registration:** FA24-BED-034  
**Focus district:** Bahawalnagar (k = 34, district code 202)  
**Language:** R

A household receives foreign remittances if `hh_inc_remit_for` is greater than zero. Households with a missing value are left out of every share. Shares are weighted by `hhweight`.

## Question 1: District shares and the join

- Map units receiving a value: **126** of 133
- Districts with fewer than 50 households: **7**
- Districts with a share of exactly zero: **43**

## Question 2: When quantiles break down

**Quantile breaks (%):** 0, 0, 0.77, 3.62, 9.57, 37.68

The first two breaks are both zero, so one of the five classes has no width. This happens because 43 of 126 districts (34%) are exactly zero, more than the 20% that one quantile class should hold. Only four distinct classes remain, the lowest mixes zeros with small positive shares, and the top class is very wide.

**Own breaks (%):** 0 as its own class, then up to 2, 5, 10, 20 and 37.68

**Fisher-Jenks breaks (%):** 0, 2.87, 8.91, 17.23, 26.82, 37.68

![District classifications](figures/q2_district_classifications.svg)

### Defence of my classification

Fisher-Jenks minimises variation within classes, but here its first class (0 to 2.87%) holds 71 of the 126 districts. It therefore merges 43 districts with no sampled recipient and 28 that do record receipt. My classification gives zero its own class, then splits the crowded lower range using memorable round breaks. This reveals differences that Fisher-Jenks hides. The trade-off is that my breaks reflect judgement rather than statistical optimisation, and the top class is wide.

## Question 3: Province against district

| Province | Weighted share (%) |
|---|---|
| Khyber Pakhtunkhwa | 12.7 |
| Punjab (including Islamabad) | 5.6 |
| Sindh | 0.3 |
| Balochistan | 0.4 |

![Province against district](figures/q3_province_vs_district.svg)

### What the province map hides

The province map gives every district in a province one colour, hiding the large differences within it. Punjab's 5.6% conceals Gujrat at 29.1% and Nankana Sahib at 0.5%. Khyber Pakhtunkhwa's 12.7% covers a range from 1.8% in Lakki Marwat to 37.7% in Hangu. Bahawalnagar, at only 0.95%, is badly misrepresented by the much higher Punjab average. Sindh and Balochistan also appear uniformly low, although many of their districts record zero while others reach about 2%.

## Question 4: Focus district

- District: **Bahawalnagar**
- Share: **0.95%**
- Households in the file: **296**
- Fisher-Jenks class: **1**

### Does a zero share mean no household receives money from abroad?

No. A zero share only means that no sampled household reported foreign remittance income. Households outside the sample may still receive money, and some recipients may not report it. My focus district, Bahawalnagar, is not zero: 3 of 295 households with a recorded value report receipt, giving a weighted share of 0.95%. This estimate rests on very few recipients. It also falls in Fisher-Jenks class 1 with all 43 zero districts, so that map cannot distinguish them.

## Question 5: Critique and redesign

### Three weaknesses of the Fisher-Jenks map

1. **Classification:** class 1 holds 71 districts (56%), including all 43 zeros, so differences at the low end disappear.
2. **Sample size:** colour shows no precision. A cross marks districts with fewer than 50 households but not how uncertain their shares are.
3. **Area distortion:** visual weight follows land area, not households. Large districts dominate, while Karachi and Lahore are barely visible.

The most serious weakness is that the classes hide exact values and their uncertainty.

![Redesign](figures/q5_redesign_dotplot.svg)

### What the redesign shows and gives up

The redesign is a dot plot showing all 126 surveyed districts separately, grouped by province, with each weighted share, its sample size and an approximate 95% interval. Unlike the Fisher-Jenks map, it separates zero from small positive values and shows how precise each estimate is. For example, Sherani's zero comes from only 26 households and is compatible with a share of about 20%, whereas Karachi West's zero, based on 261 households, is far more precise. Small urban districts that are barely visible on the map also receive equal space. Dashed lines show how far each district differs from its province average. The redesign gives up geography: readers can no longer see the clusters in northern Khyber Pakhtunkhwa and northern Punjab, or identify which districts are neighbours. It is also longer and slower to read. Finally, the intervals ignore survey clustering, so the true uncertainty is wider.
