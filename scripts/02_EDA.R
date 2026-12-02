################ MMGMT 724 - Group Project - 02_EDA.R ################
# Group #5: Ruikang Wang, Yiran (Lexi) Wang, Sergei Chernyshev, Junyi Wu, Zheyu Wang

# MovieLens: Exploratory Data Analysis
# Seven figures used in the report

library(data.table)
library(ggplot2)
library(scales)

ratings <- fread("../data/cleaned/ratings_valid.csv")
movies <- fread("../data/cleaned/movies_clean.csv")

# Use the same colors and theme for all figures.
blue <- "#4472C4"
red <- "#D9534F"
group_colors <- c("#94B5DE", "#4472C4", "#24477D")
group_names <- c("Low Activity", "Medium Activity", "High Activity")

theme_set(theme_minimal() + theme(
  plot.title = element_text(face = "bold", size = 16),
  axis.title = element_text(size = 12),
  panel.grid.minor = element_blank()
))

# 1. Reviewer activity ---------------------------------------------------
# Each row represents one reviewer.
user_activity <- ratings[, .(
  Total_Ratings = .N,
  Average_Rating = mean(rating)
), by = userId]

# Zoom in without removing highly active reviewers.
fig1 <- ggplot(user_activity, aes(Total_Ratings)) +
  geom_histogram(binwidth = 50, boundary = 0, fill = blue, color = "white") +
  coord_cartesian(xlim = c(0, 1500)) +
  scale_x_continuous(breaks = seq(0, 1500, 250), labels = label_comma()) +
  scale_y_continuous(labels = label_comma()) +
  labs(title = "Distribution of Reviewer Activity",
       subtitle = "Focused view of users with up to 1,500 ratings",
       x = "Number of Ratings per User", y = "Number of Users",
       caption = "Display range restricted; all observations retained.")
print(fig1)

# 2. Reviewer activity and average rating ---------------------------------
# Compare the original activity measure with its natural logarithm.
user_activity[, Log_Activity := log(Total_Ratings)]

fig2_1 <- ggplot(user_activity, aes(Total_Ratings, Average_Rating)) +
  geom_point(color = blue, alpha = 0.15, size = 1) +
  geom_smooth(method = "lm", formula = y ~ x, color = red, linewidth = 1.2) +
  scale_x_continuous(labels = label_comma()) +
  scale_y_continuous(breaks = seq(0.5, 5, 0.5)) +
  labs(title = "Reviewer Activity vs. Average Rating",
       subtitle = "Original reviewer activity measure",
       x = "Number of Ratings per User", y = "Average Movie Rating")
print(fig2_1)

fig2_2 <- ggplot(user_activity, aes(Log_Activity, Average_Rating)) +
  geom_point(color = blue, alpha = 0.15, size = 1) +
  geom_smooth(method = "lm", formula = y ~ x, color = red, linewidth = 1.2) +
  scale_y_continuous(breaks = seq(0.5, 5, 0.5)) +
  labs(title = "Log-Transformed Reviewer Activity vs. Average Rating",
       subtitle = "Natural logarithm of total ratings per user",
       x = "Log(Number of Ratings per User)", y = "Average Movie Rating")
print(fig2_2)

# 3. Average rating by activity group -------------------------------------
# Use the 25th and 75th percentiles to define the three activity groups.
q1 <- quantile(user_activity$Total_Ratings, 0.25)
q3 <- quantile(user_activity$Total_Ratings, 0.75)

user_activity[, Activity_Group := fifelse(
  Total_Ratings <= q1, "Low Activity",
  fifelse(Total_Ratings <= q3, "Medium Activity", "High Activity")
)]
user_activity[, Activity_Group := factor(Activity_Group, levels = group_names)]

# Average the reviewer-level means so every reviewer has equal weight.
group_summary <- user_activity[, .(
  Number_of_Users = .N,
  Mean_Rating = mean(Average_Rating)
), by = Activity_Group][order(Activity_Group)]
print(group_summary)

fig3 <- ggplot(group_summary, aes(Activity_Group, Mean_Rating, fill = Activity_Group)) +
  geom_col(width = 0.6) +
  geom_text(aes(label = round(Mean_Rating, 3)), vjust = -0.5, size = 4) +
  scale_fill_manual(values = group_colors) +
  scale_y_continuous(limits = c(0, 5), breaks = 0:5) +
  labs(title = "Average Rating by Reviewer Activity Group",
       subtitle = "Each reviewer receives equal weight",
       x = "Reviewer Activity Group", y = "Average Movie Rating") +
  theme(legend.position = "none", panel.grid.major.x = element_blank())
print(fig3)

# 4. Rating distribution by activity group --------------------------------
fig4 <- ggplot(user_activity, aes(Activity_Group, Average_Rating, fill = Activity_Group)) +
  geom_boxplot(width = 0.5, alpha = 0.8, outlier.alpha = 0.2, outlier.size = 1) +
  scale_fill_manual(values = group_colors) +
  scale_y_continuous(breaks = seq(0.5, 5, 0.5)) +
  labs(title = "Distribution of Average Ratings by Activity Group",
       subtitle = "Comparison of individual reviewers' average ratings",
       x = "Reviewer Activity Group", y = "Average Movie Rating") +
  theme(legend.position = "none", panel.grid.major.x = element_blank())
print(fig4)

# 5. Within-movie rating differences --------------------------------------
ratings_activity <- merge(ratings, user_activity[, .(userId, Activity_Group)],
                          by = "userId", all.x = TRUE)

movie_group_summary <- ratings_activity[, .(
  Number_of_Ratings = .N,
  Mean_Rating = mean(rating)
), by = .(movieId, Activity_Group)]

# Keep movies with at least five ratings in each of the three groups.
eligible_movies <- movie_group_summary[Number_of_Ratings >= 5,
  .(Number_of_Groups = uniqueN(Activity_Group)), by = movieId
][Number_of_Groups == 3, movieId]

movie_comparison <- dcast(movie_group_summary[movieId %in% eligible_movies],
                          movieId ~ Activity_Group, value.var = "Mean_Rating")
movie_comparison[, High_vs_Low := `High Activity` - `Low Activity`]
mean_difference <- mean(movie_comparison$High_vs_Low)

fig5 <- ggplot(movie_comparison, aes(High_vs_Low)) +
  geom_histogram(binwidth = 0.1, fill = blue, color = "white") +
  geom_vline(xintercept = 0, color = red, linetype = "dashed", linewidth = 1) +
  geom_vline(xintercept = mean_difference, color = "#24477D", linewidth = 1.2) +
  scale_y_continuous(labels = label_comma()) +
  labs(title = "Distribution of Within-Movie Rating Differences",
       subtitle = "High-activity ratings minus low-activity ratings",
       x = "Difference in Average Rating (Stars)", y = "Number of Movies",
       caption = "Red dashed line: zero difference; blue line: mean difference.")
print(fig5)

# 6. Genre preferences by activity group ----------------------------------
# Split movies with multiple genres into separate genre entries.
movie_genres <- unique(movies[, .(Genre = unlist(strsplit(genres, "\\|"))),
                              by = movieId])
movie_genres <- movie_genres[!is.na(Genre) & !Genre %in% c("", "(no genres listed)")]

# Reuse movie-level counts rather than joining every individual rating again.
genre_activity <- merge(movie_group_summary, movie_genres,
                        by = "movieId", allow.cartesian = TRUE)
genre_group_summary <- genre_activity[, .(
  Number_of_Ratings = sum(Number_of_Ratings)
), by = .(Genre, Activity_Group)]

# A rating counts once for each genre assigned to its movie.
genre_group_summary[, Genre_Share := 100 * Number_of_Ratings / sum(Number_of_Ratings),
                    by = Activity_Group]

fig6 <- ggplot(genre_group_summary, aes(Activity_Group, Genre, fill = Genre_Share)) +
  geom_tile(color = "white") +
  geom_text(aes(label = paste0(round(Genre_Share, 1), "%")), size = 3) +
  scale_fill_gradient(low = "#EBF2FA", high = blue) +
  labs(title = "Genre Preferences by Reviewer Activity Group",
       x = "Reviewer Activity Group", y = "Movie Genre", fill = "Genre Share (%)") +
  theme(panel.grid = element_blank())
print(fig6)
