################ MMGMT 724 - Group Project - 03_analysis.R ################
# Group #5: Ruikang Wang, Yiran (Lexi) Wang, Sergei Chernyshev, Junyi Wu, Zheyu Wang

################ 0. SETUP ################
# install.packages("fixest")   # run once
library(fixest)                 # feols() = lm() with fixed effects (many movie/user dummies)

# Session -> Set Working Directory -> To Source File Location, then:
ratings <- read.csv("../data/cleaned/ratings_valid.csv")
str(ratings)
length(unique(ratings$userId))  # 16,876 users, 5.4 million ratings

# Random sample of 1,500 users WITH ALL THEIR RATINGS (about 9% of users, < 500k rows).
# We sample users, not single ratings: experience = the number of ratings in the user's history,
# so every sampled user must keep the complete history.
set.seed(724)
sample_users <- sample(unique(ratings$userId), 1500)
ratings <- subset(ratings, userId %in% sample_users)
nrow(ratings)
summary(ratings$rating)

################ 1. PREPARE THE DATA ################
# Time of the rating (seconds) and year of the rating
ratings$time <- as.numeric(as.POSIXct(ratings$tstamp, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
ratings$year <- as.numeric(substr(ratings$tstamp, 1, 4))
ratings$tstamp <- NULL

# Rating updates: the same user rated the same movie more than once -> keep the latest rating
ratings <- ratings[order(ratings$time), ]
sum(duplicated(paste(ratings$userId, ratings$movieId)))
ratings <- ratings[!duplicated(paste(ratings$userId, ratings$movieId), fromLast = TRUE), ]
nrow(ratings)

# X (across users): total number of movies the user rated
ratings$total_n <- ave(ratings$rating, ratings$userId, FUN = length)
View(ratings)
# X (within user): number of movies the user had rated BEFORE this rating
# (ratings made at the same second get the same number)
ratings$prior_n <- ave(ratings$time, ratings$userId, FUN = function(t) rank(t, ties.method = "min")) - 1

# Activity groups by quartiles of the number of ratings per user (as in 02_EDA.R)
n_per_user <- tapply(ratings$rating, ratings$userId, length)
summary(n_per_user)
q1 <- quantile(n_per_user, 0.25)
q3 <- quantile(n_per_user, 0.75)
ratings$group <- ifelse(ratings$total_n <= q1, "Low", ifelse(ratings$total_n <= q3, "Medium", "High"))
ratings$group <- relevel(as.factor(ratings$group), ref = "Low")
table(ratings$group)

################ 2. FIGURE: RATING VS THE MOVIE'S AVERAGE, BY EXPERIENCE ################
ratings$movie_avg <- ave(ratings$rating, ratings$movieId)                # average rating of the movie
ratings$movie_n   <- ave(ratings$rating, ratings$movieId, FUN = length)  # number of ratings of the movie
ratings$gap       <- ratings$rating - ratings$movie_avg                  # above (+) / below (-) the movie average
ratings$bin       <- cut(ratings$total_n, breaks = c(0, 10, 25, 50, 100, 250, 500, 1000, 10000),
                         labels = c("1-10", "11-25", "26-50", "51-100", "101-250",
                                    "251-500", "501-1000", "1000+"))       # experience bins
fig_data <- subset(ratings, movie_n >= 10)                                # movies with at least 10 ratings
fig <- tapply(fig_data$gap, fig_data$bin, mean)
fig
plot(fig, type = "b", pch = 19, col = "darkblue", xaxt = "n",
     xlab = "Total ratings of the reviewer", ylab = "Rating minus the movie's average (stars)",
     main = "More experienced reviewers rate the same movie lower")
axis(1, at = 1:length(fig), labels = names(fig), cex.axis = 0.8)
abline(h = 0, lty = 2)

################ 3. REGRESSIONS: LOG, NONLINEAR, FIXED EFFECTS ################
# Y = rating (0.5-5 stars), one row = one rating.
# feols(y ~ x | movieId) is the same as lm(y ~ x + as.factor(movieId)), but works with 80,000 movies.
# cluster = ~userId: one user gives many ratings, so standard errors are clustered by user.

# M0: no fixed effects
m0 <- feols(rating ~ log(total_n), data = ratings, cluster = ~userId)
summary(m0)
coef(m0)[2] * log(2)            # doubling the number of ratings -> change in stars

# M1: different reviewers, the SAME movie (movie FE) and year (year FE) - replication of the article
m1 <- feols(rating ~ log(total_n) | movieId + year, data = ratings, cluster = ~userId)
summary(m1)
coef(m1) * log(2)               # doubling the number of ratings -> change in stars

# M1 with X and X^2 (X in thousands of ratings, so the coefficients were easy to read)
ratings$total_k <- ratings$total_n / 1000
m1_x2 <- feols(rating ~ total_k + I(total_k^2) | movieId + year, data = ratings, cluster = ~userId)
summary(m1_x2)
b <- coef(m1_x2)
-b[1] / (2 * b[2]) * 1000       # turning point (number of ratings)
range(ratings$total_n)          # is the turning point inside the data?

# M1 with log(X) and log(X)^2: does the drop get steeper for heavy users?
m1_log2 <- feols(rating ~ log(total_n) + I(log(total_n)^2) | movieId + year, data = ratings, cluster = ~userId)
summary(m1_log2)
b <- coef(m1_log2)
exp(-b[1] / (2 * b[2]))         # turning point (number of ratings)
# change in the predicted rating when experience doubles: 10 -> 20, 100 -> 200, 1000 -> 2000 ratings
(b[1] * log(20)   + b[2] * log(20)^2)   - (b[1] * log(10)   + b[2] * log(10)^2)
(b[1] * log(200)  + b[2] * log(200)^2)  - (b[1] * log(100)  + b[2] * log(100)^2)
(b[1] * log(2000) + b[2] * log(2000)^2) - (b[1] * log(1000) + b[2] * log(1000)^2)

# M1 with activity groups (Low = baseline)
m1_grp <- feols(rating ~ group | movieId + year, data = ratings, cluster = ~userId)
summary(m1_grp)
confint(m1_grp)

# M2: the SAME reviewer as experience grows (user FE + movie FE + year FE)
m2 <- feols(rating ~ log(1 + prior_n) | userId + movieId + year, data = ratings, cluster = ~userId)
summary(m2)
coef(m2) * log(2)               # doubling (1 + prior ratings) -> change in stars

# M2 with X and X^2
ratings$prior_k <- ratings$prior_n / 1000
m2_x2 <- feols(rating ~ prior_k + I(prior_k^2) | userId + movieId + year, data = ratings, cluster = ~userId)
summary(m2_x2)
b <- coef(m2_x2)
-b[1] / (2 * b[2]) * 1000       # turning point (number of prior ratings)
range(ratings$prior_n)

# All models side by side
etable(m0, m1, m1_x2, m1_log2, m1_grp, m2, m2_x2)

################ 4. INTERACTIONS: EXPERIENCE x GENRE ################
# Genres come from movies_clean.csv (a movie can have several genres, e.g. "Comedy|Drama")
movies <- read.csv("../data/cleaned/movies_clean.csv")
ratings <- merge(ratings, movies[, c("movieId", "genres")], by = "movieId")
nrow(ratings)                   # a few ratings of movies missing from movies_clean.csv are dropped

# The most popular genres (number of ratings): Drama, Comedy, Action, Thriller, Adventure
sort(table(unlist(strsplit(ratings$genres, "|", fixed = TRUE))), decreasing = TRUE)

# Dummies for the top 5 genres (TRUE = the movie has this genre)
ratings$drama     <- grepl("Drama", ratings$genres)
ratings$comedy    <- grepl("Comedy", ratings$genres)
ratings$action    <- grepl("Action", ratings$genres)
ratings$thriller  <- grepl("Thriller", ratings$genres)
ratings$adventure <- grepl("Adventure", ratings$genres)

View(ratings)

# One model per genre (same as M1 + interaction). The genre is constant within a movie,
# so the movie FE absorb it and only the interaction is estimated:
#   log(total_n)           = experience slope for movies WITHOUT this genre
#   log(total_n):dramaTRUE = DIFFERENCE in the slope for movies WITH this genre
#   slope for dramas       = b[1] + b[2]
m_drama <- feols(rating ~ log(total_n) + log(total_n):drama | movieId + year, data = ratings, cluster = ~userId)
summary(m_drama)
b <- coef(m_drama)
b[1] * log(2)                   # doubling experience -> change in stars, other movies
(b[1] + b[2]) * log(2)          # doubling experience -> change in stars, dramas

m_comedy <- feols(rating ~ log(total_n) + log(total_n):comedy | movieId + year, data = ratings, cluster = ~userId)
summary(m_comedy)
b <- coef(m_comedy)
b[1] * log(2)                   # other movies
(b[1] + b[2]) * log(2)          # comedies

m_action <- feols(rating ~ log(total_n) + log(total_n):action | movieId + year, data = ratings, cluster = ~userId)
summary(m_action)
b <- coef(m_action)
b[1] * log(2)                   # other movies
(b[1] + b[2]) * log(2)          # action movies

m_thriller <- feols(rating ~ log(total_n) + log(total_n):thriller | movieId + year, data = ratings, cluster = ~userId)
summary(m_thriller)
b <- coef(m_thriller)
b[1] * log(2)                   # other movies
(b[1] + b[2]) * log(2)          # thrillers

m_adventure <- feols(rating ~ log(total_n) + log(total_n):adventure | movieId + year, data = ratings, cluster = ~userId)
summary(m_adventure)
b <- coef(m_adventure)
b[1] * log(2)                   # other movies
(b[1] + b[2]) * log(2)          # adventure movies

# All genre models side by side
etable(m_drama, m_comedy, m_action, m_thriller, m_adventure)

################ 5. MODEL WITHOUT THE FIRST 30 DAYS ################
# Right after joining, many users rate a big batch of movies they saw long ago (often favourites).
# These ratings are made while experience is still low, so they alone could create the negative effect.
# Check: drop each user's ratings from the first 30 days after the user's first rating
# (the sign-up date is not in the data, so the first rating stands in for it).
ratings$first_time  <- ave(ratings$time, ratings$userId, FUN = min)    # time of the user's first rating
ratings$days        <- (ratings$time - ratings$first_time) / (60 * 60 * 24)   # days since the first rating
ratings$first_month <- ifelse(ratings$days < 30, 1, 0)
mean(ratings$first_month)       # share of ratings made in the first 30 days

# Are first-month ratings higher? (t-test, Lec 5)
tapply(ratings$rating, ratings$first_month, mean)
t.test(rating ~ first_month, data = ratings)

# Ratings made after the first 30 days
later <- subset(ratings, first_month == 0)
nrow(later)
length(unique(later$userId))    # users who keep rating after their first month

# M1 and M2 again, without the first 30 days
# (total_n and prior_n still count ALL of the user's ratings, including the first month)
m1_late <- feols(rating ~ log(total_n) | movieId + year, data = later, cluster = ~userId)
summary(m1_late)
coef(m1_late) * log(2)          # doubling the number of ratings -> change in stars

m2_late <- feols(rating ~ log(1 + prior_n) | userId + movieId + year, data = later, cluster = ~userId)
summary(m2_late)
coef(m2_late) * log(2)          # doubling (1 + prior ratings) -> change in stars

# Side by side: all ratings vs without the first 30 days
etable(m1, m1_late, m2, m2_late)

################ 6. EXPECTATIONS BEFORE WATCHING (B1) ################
# Do experienced users expect lower ratings even BEFORE they watch a movie?
# beliefs_clean.csv: users were asked what rating they expect to give a movie they have not seen yet.
beliefs <- read.csv("../data/cleaned/beliefs_clean.csv")
beliefs <- subset(beliefs, userId %in% sample_users & isSeen == 0 &
                    userPredictRating %in% seq(0.5, 5, 0.5))   # same 1,500 users, unseen movies only

View(beliefs)

nrow(beliefs)
length(unique(beliefs$userId))
summary(beliefs$userPredictRating)

# Time and month of the answer
beliefs$time  <- as.numeric(as.POSIXct(beliefs$tstamp, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
beliefs$month <- substr(beliefs$tstamp, 1, 7)

# Experience at the moment of the answer: number of movies the user had rated BEFORE answering
# (the same idea as prior_n in M2)
r_b <- subset(ratings, userId %in% beliefs$userId, select = c(userId, time))
beliefs$prior_n <- sapply(1:nrow(beliefs), function(i)
  sum(r_b$userId == beliefs$userId[i] & r_b$time < beliefs$time[i]))
summary(beliefs$prior_n)

# B1 without fixed effects
b1_base <- feols(userPredictRating ~ log(1 + prior_n), data = beliefs, cluster = ~userId)
summary(b1_base)

# B1 with movie FE (the SAME movie) and month FE (the same month of the survey)
b1_fe <- feols(userPredictRating ~ log(1 + prior_n) | movieId + month, data = beliefs, cluster = ~userId)
summary(b1_fe)
coef(b1_fe) * log(2)            # doubling (1 + prior ratings) -> change in the expected rating

etable(b1_base, b1_fe)
