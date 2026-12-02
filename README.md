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