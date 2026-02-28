/* =========================================
   STEP 2: CREATE TABLES
========================================= */

/* USERS TABLE
   Stores all users of the system */

CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,        -- auto increment id
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


/* POSTS TABLE
   Each post belongs to one user */

CREATE TABLE posts (
    post_id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(user_id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    like_count INT DEFAULT 0,          -- auto update using trigger
    comment_count INT DEFAULT 0        -- auto update using trigger
);


/* LIKES TABLE
   Stores which user liked which post */

CREATE TABLE likes (
    like_id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(user_id) ON DELETE CASCADE,
    post_id INT REFERENCES posts(post_id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, post_id)           -- one user can like only once
);


/* COMMENTS TABLE
   Stores comments on posts */

CREATE TABLE comments (
    comment_id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(user_id) ON DELETE CASCADE,
    post_id INT REFERENCES posts(post_id) ON DELETE CASCADE,
    comment_text TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);



/* =========================================
   STEP 3: INSERT SAMPLE DATA
========================================= */

/* Insert Users */

INSERT INTO users (username, email) VALUES
('rahul', 'rahul@gmail.com'),
('ananya', 'ananya@gmail.com'),
('vikram', 'vikram@gmail.com'),
('megha', 'megha@gmail.com'),
('arjun', 'arjun@gmail.com');


/* Insert Posts */

INSERT INTO posts (user_id, content) VALUES
(1, 'Learning PostgreSQL analytics!'),
(2, 'Backend development is fun!'),
(3, 'Window functions are powerful.'),
(4, 'Triggers make databases smart.'),
(5, 'SQL ranking queries are interesting.');


/* =========================================
   STEP 4: CREATE TRIGGERS
   Automatically update like & comment count
========================================= */


/* FUNCTION FOR LIKE COUNT */

CREATE OR REPLACE FUNCTION update_like_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE posts
        SET like_count = like_count + 1
        WHERE post_id = NEW.post_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE posts
        SET like_count = like_count - 1
        WHERE post_id = OLD.post_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;


/* TRIGGER FOR LIKE */

CREATE TRIGGER like_trigger
AFTER INSERT OR DELETE ON likes
FOR EACH ROW
EXECUTE FUNCTION update_like_count();



/* FUNCTION FOR COMMENT COUNT */

CREATE OR REPLACE FUNCTION update_comment_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE posts
        SET comment_count = comment_count + 1
        WHERE post_id = NEW.post_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE posts
        SET comment_count = comment_count - 1
        WHERE post_id = OLD.post_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;


/* TRIGGER FOR COMMENT */

CREATE TRIGGER comment_trigger
AFTER INSERT OR DELETE ON comments
FOR EACH ROW
EXECUTE FUNCTION update_comment_count();



/* =========================================
   STEP 5: INSERT LIKES (AFTER TRIGGER)
========================================= */

INSERT INTO likes (user_id, post_id) VALUES
(2,1),(3,1),(4,1),
(1,2),(3,2),
(1,3),(2,3),(4,3),(5,3),
(2,4),
(1,5),(2,5),(3,5);


/* =========================================
   STEP 6: INSERT COMMENTS
========================================= */

INSERT INTO comments (user_id, post_id, comment_text) VALUES
(2,1,'Great work!'),
(3,1,'Keep going!'),
(4,2,'Nice post'),
(5,3,'Very useful'),
(1,3,'Thanks!'),
(3,5,'Interesting concept');



/* =========================================
   STEP 7: CREATE ENGAGEMENT VIEW
========================================= */

/* Engagement Formula:
   engagement = (likes * 2) + (comments * 3)
*/

CREATE VIEW post_engagement AS
SELECT 
    p.post_id,
    u.username,
    p.content,
    p.like_count,
    p.comment_count,
    (p.like_count * 2 + p.comment_count * 3) AS engagement_score
FROM posts p
JOIN users u ON p.user_id = u.user_id;



/* =========================================
   STEP 8: RANK POSTS USING WINDOW FUNCTION
========================================= */

SELECT 
    post_id,
    username,
    content,
    engagement_score,
    RANK() OVER (ORDER BY engagement_score DESC) AS rank_position
FROM post_engagement;



/* =========================================
   STEP 9: USER ENGAGEMENT REPORT
========================================= */

SELECT 
    u.username,
    SUM(p.like_count) AS total_likes_received,
    SUM(p.comment_count) AS total_comments_received
FROM users u
JOIN posts p ON u.user_id = p.user_id
GROUP BY u.username
ORDER BY total_likes_received DESC;



/* =========================================
   STEP 10: EXPORT REPORT TO CSV
========================================= */

/* Change file path according to your system */

SELECT * FROM post_engagement;