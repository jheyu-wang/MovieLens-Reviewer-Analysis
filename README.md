# MovieLens Reviewer Analysis

MMGMT 724 Final Research Project — Group #5:Ruikang Wang, Yiran (Lexi) Wang, Sergei Chernyshev, Junyi Wu, Zheyu Wang

## 1. Project Objective

Do more experienced reviewers give lower ratings to the same movie? We test the main claim of Bondi, Rossi & Stevens (2025), *"Research: How Top Reviewers Skew Online Ratings"* (Harvard Business Review), on the MovieLens Beliefs 2024 dataset. We also extend it with a within-reviewer panel, genre interactions and a robustness check that drops each user's first 30 days.

## 2. Quick Start: How to Run the Analysis

### 2.1 Put the data in place

Download the raw data from the shared Google Drive (link in Section 3). Copy all six CSV files and the original `README.txt` into `data/raw/`. Do not change the raw files.

```
MovieLens-Reviewer-Analysis/
├── data/
│   ├── raw/        <- six raw CSV files + README.txt (not on GitHub)
│   └── cleaned/    <- created by 01_data_cleaning.R (not on GitHub)
├── scripts/
│   ├── 01_data_cleaning.R
│   ├── 02_EDA.R
│   └── 03_analysis.R
├── outputs/        <- figure and screenshots of R output used in the report
├── reports/
│   └── process_report.docx
├── .gitignore
└── README.md
```

### 2.2 Install the R packages (once)

```r
install.packages(c("tidyverse", "data.table", "ggplot2", "scales", "fixest"))
```

`mgcv`, which 02_EDA.R uses for the GAM curve, already comes with R. Note that `01_data_cleaning.R` reinstalls `tidyverse` on its first line, so it needs internet.

### 2.3 Run the scripts in order

For **every** script:

1. Open the script in RStudio.
2. Go to **Session → Set Working Directory → To Source File Location**. All paths in the scripts start from the `scripts/` folder, e.g. `../data/cleaned/ratings_valid.csv`.
3. Run it line by line (Ctrl + Enter), or click **Source**.

| Order | Script | What it does | Input → Output | Packages | Run time |
|---|---|---|---|---|---|
| 1 | `01_data_cleaning.R` | Combines the two rating files and removes missing or invalid ratings and exact duplicates. Also cleans the beliefs and recommendation data. | `data/raw/` → 4 files in `data/cleaned/` | tidyverse | a few minutes |
| 2 | `02_EDA.R` | Exploratory analysis: rating distribution, reviewer activity and activity groups, within-movie comparison, genres, beliefs, recommender predictions. | `data/cleaned/` → plots and tables in the console | data.table, ggplot2, scales | ~1 min |
| 3 | `03_analysis.R` | Models: activity regressions, nonlinear terms, genre interactions, the first-30-days check and expectations before watching (details below). | `data/cleaned/` → results in the console | fixest | ~1 min |

If `data/cleaned/` already contains the four cleaned files (they are also on the Google Drive), you can skip step 1.

### 2.4 What is inside 03_analysis.R

| Part | Content |
|---|---|
| 0. Setup | Read `ratings_valid.csv`. Draw a **random sample of 1,500 users with all their ratings** (`set.seed(724)`, about 449k ratings). |
| 1. Prepare the data | Keep the latest rating when a user re-rated a movie. Build `total_n` (movies rated by the user in total) and `prior_n` (movies rated before this rating). Build activity groups (Low / Medium / High). |
| 2. Figure | Rating minus the movie's average, by reviewer experience. The plot is exported from the Plots pane as `outputs/Difference of rating by experience.png`. |
| 3. Regressions | M0 (no fixed effects), M1 (movie + year FE), M1 with X² and log², M1 with activity groups, M2 (user + movie + year FE: the same reviewer over time). |
| 4. Interactions | Experience × genre for the five most-rated genres (Drama, Comedy, Action, Thriller, Adventure). |
| 5. Without the first 30 days | t-test of first-month vs later ratings. M1 and M2 re-estimated without each user's first 30 days. |
| 6. Expectations before watching (B1) | Uses `beliefs_clean.csv` for the same 1,500 users and unseen movies only. Regresses the expected rating on log(1 + movies rated before answering), without FE and with movie + month FE. |

Notes:

- `feols()` from `fixest` estimates the same model as `lm()` with `as.factor()` dummies, but it can handle about 17,600 movie fixed effects. Standard errors are clustered by user.
- We sample whole users, not single ratings, because experience is measured from each user's full rating history.
- `View(ratings)` lines only open the data viewer, so you can skip them.
- Results are printed in the console. Screenshots of the outputs are saved in `outputs/` and used in `reports/process_report.docx`.

## 3. Shared Resources

- GitHub (R code and analysis):
  https://github.com/jheyu-wang/MovieLens-Reviewer-Analysis

- Google Drive (raw and cleaned datasets):
  https://drive.google.com/drive/folders/1JjkrxNHZsZA-Yyl4vTRrMs8ws0bzv_GF?usp=sharing

- Dataset: MovieLens Beliefs 2024 (Release 2)

We use GitHub to share code and research progress, and Google Drive to store large datasets.

## 4. How to Connect RStudio to GitHub

These steps only need to be completed once.

### Step 1: Accept the GitHub Invitation

Accept the collaborator invitation sent by the repository owner.

### Step 2: Check Whether Git Is Installed

Open RStudio, select the Terminal tab, and run:

```bash
git --version
```

If Git is not installed, download it from:
https://git-scm.com/downloads

### Step 3: Connect RStudio to Our Repository

In RStudio, go to:

File → New Project → Version Control → Git

Enter the following repository URL:

```
https://github.com/jheyu-wang/MovieLens-Reviewer-Analysis.git
```

Choose your preferred local directory and click Create Project.

All existing R scripts will be downloaded to your computer.

### Step 4: Download the Datasets

See Section 2.1. If the `data/raw` and `data/cleaned` folders do not exist yet, create them in the project folder.

## 5. How to Contribute Your Work

Follow these steps every time you work on the project.

### Step 1: Download the Latest Updates

Before starting, make sure your previous changes are saved and committed.

Run the following in the RStudio Terminal:

```bash
git pull origin main
```

This downloads the latest updates from other team members.

### Step 2: Write Your R Code

Create or edit your R script inside the `scripts` folder.

Use relative file paths that start from the `scripts/` folder (Session → Set Working Directory → To Source File Location), so everyone can run the same code on their computers.

For example:

```r
movies <- read.csv("../data/cleaned/movies_clean.csv")
```

### Step 3: Save Your Work

- Mac: Command + S
- Windows: Ctrl + S

### Step 4: Check Your Changes

In the Terminal, run:

```bash
git status
```

### Step 5: Add Your Script

For example:

```bash
git add scripts/03_analysis.R
```

Replace the filename with your actual R script filename.

### Step 6: Commit Your Work

```bash
git commit -m "Add genre interactions"
```

Use a short message describing what you have completed.

### Step 7: Synchronize and Push to GitHub

```bash
git pull --rebase origin main
git push origin main
```

If Git asks you to authenticate, use GitHub's supported sign-in or credential manager.

If a merge conflict occurs, contact the team before proceeding. Do not force-push.

Refresh the GitHub webpage to confirm that your changes have been uploaded.

## 6. Research Progress

- [x] Create GitHub repository and shared Google Drive folder
- [x] Download and import six datasets
- [x] Clean and merge datasets (`01_data_cleaning.R`, Lexi & Zheyu)
- [x] Exploratory data analysis (`02_EDA.R`, Ruikang)
- [x] Regression analysis with fixed effects, nonlinear terms and genre interactions (`03_analysis.R`, Sergei)
- [x] Robustness check: model without each user's first 30 days (`03_analysis.R`)
- [ ] Final report (max 4 pages + appendix)
- [ ] Presentation slides

## 7. Dataset Overview

| Dataset | Observations |
|---|---:|
| Movies | 105,071 |
| Original ratings | 2,046,124 |
| Additional ratings | 4,185,688 |
| Beliefs | 3,004,084 |
| Movie elicitation | 84,058 |
| Recommendations | 1,285,664 |

- Original reviewers: 4,418
- Additional reviewers: 12,490
- Overlapping reviewers: 0
- Combined reviewers: 16,908
- Combined rating observations before cleaning: 6,231,812
- Valid ratings after cleaning (`ratings_valid.csv`): 5,414,933 from 16,876 users
- Historical rating coverage: 1997–2024
- Belief nonresponse rate: approximately 98.8%

## 8. Git Commands Cheat Sheet

| Command | Purpose |
|---|---|
| git pull | Download latest updates |
| git status | Check local changes |
| git add | Select files to commit |
| git commit | Save a version of your work |
| git push | Upload changes to GitHub |

## 9. Team Collaboration Rules

1. Always pull the latest updates before starting work.
2. Never modify the original raw datasets.
3. Never upload large CSV files to GitHub.
4. Store cleaned datasets in Google Drive.
5. Use separate R scripts whenever possible.
6. Use relative file paths (starting from the `scripts/` folder).
7. Write clear comments and descriptive commit messages.
8. Communicate with teammates before making major changes to shared scripts.
9. Preserve the original dataset license and citation information.

## 10. Sources and Citation

**Dataset:** MovieLens Beliefs 2024 Dataset (Release 2). Official documentation:
https://files.grouplens.org/datasets/movielens/ml_belief_2024_data_release_2_README.txt

Aridor, G., Goncalves, D., Kong, R., Culver, D., and Konstan, J. A. (2024). The MovieLens Beliefs Dataset: Collecting Pre-Choice Data for Online Recommender Systems.

**Article:** Bondi, T., Rossi, M., and Stevens, R. (2025). Research: How Top Reviewers Skew Online Ratings. *Harvard Business Review*.

**Underlying paper:** Bondi, T., Rossi, M., and Stevens, R. (2025). The Good, the Bad and the Picky: Consumer Heterogeneity and the Reversal of Product Ratings. *Management Science*, 71(8), 7200–7222.
