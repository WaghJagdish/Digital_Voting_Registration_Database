/*
=============================================================================
  SMART DIGITAL VOTING REGISTRATION & ANALYTICS SYSTEM
  Advanced SQL Database Implementation
=============================================================================
*/

-- =======================================================
-- MODULE 1: DATABASE DESIGN (Schema & Constraints)
-- =======================================================

CREATE TABLE Constituencies (
    constituency_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    state VARCHAR(50) NOT NULL
);

CREATE TABLE Elections (
    election_id SERIAL PRIMARY KEY,
    election_name VARCHAR(150) NOT NULL,
    date DATE NOT NULL,
    type VARCHAR(50) NOT NULL -- e.g., National, State, Municipal
);

CREATE TABLE Candidates (
    candidate_id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    party VARCHAR(100) NOT NULL,
    constituency_id INT NOT NULL,
    FOREIGN KEY (constituency_id) REFERENCES Constituencies(constituency_id) ON DELETE CASCADE
);

CREATE TABLE Voters (
    voter_id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    age INT NOT NULL CHECK(age >= 18),
    gender VARCHAR(20) NOT NULL,
    aadhaar_no VARCHAR(12) UNIQUE NOT NULL CHECK(LENGTH(aadhaar_no) = 12),
    constituency_id INT NOT NULL,
    registration_date DATE DEFAULT CURRENT_DATE,
    FOREIGN KEY (constituency_id) REFERENCES Constituencies(constituency_id) ON DELETE CASCADE
);

CREATE TABLE Votes (
    vote_id SERIAL PRIMARY KEY,
    voter_id INT NOT NULL,
    candidate_id INT NOT NULL,
    election_id INT NOT NULL,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (voter_id) REFERENCES Voters(voter_id) ON DELETE CASCADE,
    FOREIGN KEY (candidate_id) REFERENCES Candidates(candidate_id) ON DELETE CASCADE,
    FOREIGN KEY (election_id) REFERENCES Elections(election_id) ON DELETE CASCADE,
    CONSTRAINT unique_vote UNIQUE (voter_id, election_id) -- Prevents duplicate voting per election
);

CREATE TABLE Admins (
    admin_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    role VARCHAR(50) NOT NULL
);


-- =======================================================
-- SAMPLE DATA (Insert Statements)
-- =======================================================

INSERT INTO Constituencies (name, state) VALUES
('Andheri East', 'Maharashtra'),
('Pune Cantonment', 'Maharashtra'),
('Varanasi', 'Uttar Pradesh'),
('New Delhi', 'Delhi');

INSERT INTO Elections (election_name, date, type) VALUES
('General Elections 2024', '2024-05-15', 'National'),
('State Assembly Elections 2025', '2025-02-10', 'State');

INSERT INTO Candidates (name, party, constituency_id) VALUES
('Amit Sharma', 'Progressive Party', 1),
('Sneha Patil', 'Development Front', 1),
('Rahul Verma', 'Nationalist Union', 2),
('Priya Singh', 'Progressive Party', 3),
('Arvind Kumar', 'Development Front', 4);

INSERT INTO Voters (name, age, gender, aadhaar_no, constituency_id, registration_date) VALUES
('Ramesh Nair', 45, 'Male', '123456789012', 1, '2023-01-10'),
('Kavita Joshi', 32, 'Female', '234567890123', 1, '2023-02-14'),
('Suresh Raina', 28, 'Male', '345678901234', 2, '2023-05-20'),
('Sunita Sharma', 50, 'Female', '456789012345', 3, '2023-06-11'),
('Rajesh Khanna', 60, 'Male', '567890123456', 4, '2023-08-01');

INSERT INTO Admins (name, role) VALUES
('System Superuser', 'Super Admin'),
('Region Manager', 'Electoral Officer');

INSERT INTO Votes (voter_id, candidate_id, election_id, timestamp) VALUES
(1, 1, 1, '2024-05-15 08:30:00'),
(2, 2, 1, '2024-05-15 09:15:00'),
(3, 3, 1, '2024-05-15 10:45:00'),
(4, 4, 1, '2024-05-15 11:20:00'),
(5, 5, 1, '2024-05-15 14:10:00');


-- =======================================================
-- MODULE 2: ADVANCED SQL IMPLEMENTATION
-- =======================================================

-- 1(a). Complex Queries: Total votes per candidate
SELECT c.name AS candidate_name, c.party, COUNT(v.vote_id) as total_votes
FROM Candidates c
LEFT JOIN Votes v ON c.candidate_id = v.candidate_id
GROUP BY c.candidate_id, c.name, c.party
ORDER BY total_votes DESC;

-- 1(b). Voter turnout per constituency
SELECT 
    con.name AS constituency,
    COUNT(DISTINCT v.voter_id) AS total_votes_cast,
    (SELECT COUNT(*) FROM Voters WHERE constituency_id = con.constituency_id) AS total_registered,
    ROUND(
        COUNT(DISTINCT v.voter_id) * 100.0 / 
        NULLIF((SELECT COUNT(*) FROM Voters WHERE constituency_id = con.constituency_id), 0), 2
    ) AS turnout_percentage
FROM Constituencies con
LEFT JOIN Votes v ON v.voter_id IN (SELECT voter_id FROM Voters WHERE constituency_id = con.constituency_id)
GROUP BY con.constituency_id, con.name;

-- 1(c). Age-group based voting analysis
SELECT 
    CASE 
        WHEN age BETWEEN 18 AND 25 THEN '18-25 (Youth)'
        WHEN age BETWEEN 26 AND 40 THEN '26-40 (Adults)'
        WHEN age BETWEEN 41 AND 60 THEN '41-60 (Middle Age)'
        ELSE '60+ (Seniors)'
    END AS age_group,
    COUNT(v.vote_id) AS total_votes_cast
FROM Voters vr
JOIN Votes v ON vr.voter_id = v.voter_id
GROUP BY age_group
ORDER BY total_votes_cast DESC;

-- 2. Joins: Multi-table joins for voter + candidate + election details
SELECT 
    vr.name AS voter_name,
    c.name AS candidate_voted_for,
    c.party,
    e.election_name,
    v.timestamp
FROM Votes v
JOIN Voters vr ON v.voter_id = vr.voter_id
JOIN Candidates c ON v.candidate_id = c.candidate_id
JOIN Elections e ON v.election_id = e.election_id
ORDER BY v.timestamp DESC;

-- 3. Subqueries and CTEs: Find top candidates using WITH clause
WITH CandidateVoteCounts AS (
    SELECT 
        c.candidate_id, 
        c.name AS candidate_name, 
        COUNT(v.vote_id) AS vote_count
    FROM Candidates c
    LEFT JOIN Votes v ON c.candidate_id = v.candidate_id
    GROUP BY c.candidate_id, c.name
)
SELECT candidate_name, vote_count
FROM CandidateVoteCounts
WHERE vote_count = (SELECT MAX(vote_count) FROM CandidateVoteCounts);

-- 4(a). Window Functions: Ranking candidates based on votes
SELECT 
    c.name AS candidate_name,
    c.party,
    con.name AS constituency,
    COUNT(v.vote_id) AS total_votes,
    RANK() OVER(PARTITION BY c.constituency_id ORDER BY COUNT(v.vote_id) DESC) as rank_in_constituency
FROM Candidates c
JOIN Constituencies con ON c.constituency_id = con.constituency_id
LEFT JOIN Votes v ON c.candidate_id = v.candidate_id
GROUP BY c.candidate_id, c.name, c.party, con.name, c.constituency_id;

-- 4(b). Running total of votes
SELECT 
    DATE(timestamp) AS vote_date,
    COUNT(*) AS daily_votes,
    SUM(COUNT(*)) OVER (ORDER BY DATE(timestamp)) AS running_total_votes
FROM Votes
GROUP BY DATE(timestamp)
ORDER BY vote_date;

-- 5. Set Operations: UNION, INTERSECT examples
-- View everyone currently participating in the ecosystem
SELECT name, 'Voter' AS Role FROM Voters
UNION
SELECT name, 'Candidate' AS Role FROM Candidates;

-- Intersect example to find candidates who are registered voters
SELECT name FROM Candidates
INTERSECT
SELECT name FROM Voters;


-- =======================================================
-- MODULE 3: BACKEND LOGIC
-- =======================================================

-- 1. Stored Procedures: Register a new voter
CREATE OR REPLACE PROCEDURE register_new_voter(
    p_name VARCHAR, p_age INT, p_gender VARCHAR, p_aadhaar VARCHAR, p_constituency_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_age < 18 THEN
        RAISE EXCEPTION 'Voter must be at least 18 years old.';
    END IF;
    INSERT INTO Voters (name, age, gender, aadhaar_no, constituency_id, registration_date)
    VALUES (p_name, p_age, p_gender, p_aadhaar, p_constituency_id, CURRENT_DATE);
    COMMIT;
END;
$$;

-- Stored Procedure: Cast a vote
CREATE OR REPLACE PROCEDURE cast_vote(
    p_voter_id INT, p_candidate_id INT, p_election_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO Votes(voter_id, candidate_id, election_id)
    VALUES (p_voter_id, p_candidate_id, p_election_id);
    COMMIT;
END;
$$;

-- 2. Triggers: Prevent duplicate voting (Explicit Logic Overlay)
CREATE OR REPLACE FUNCTION check_duplicate_vote()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM Votes 
        WHERE voter_id = NEW.voter_id AND election_id = NEW.election_id
    ) THEN
        RAISE EXCEPTION 'Fraud Alert: Voter % has already voted in Election %!', NEW.voter_id, NEW.election_id;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_prevent_double_voting
BEFORE INSERT ON Votes
FOR EACH ROW EXECUTE FUNCTION check_duplicate_vote();

-- Trigger: Auto Timestamp on Vote Insert
CREATE OR REPLACE FUNCTION set_vote_timestamp()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.timestamp IS NULL THEN
        NEW.timestamp := CURRENT_TIMESTAMP;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_auto_timestamp
BEFORE INSERT ON Votes
FOR EACH ROW EXECUTE FUNCTION set_vote_timestamp();

-- 3. Transactions: Ensure atomic vote casting
BEGIN;
    INSERT INTO Votes (voter_id, candidate_id, election_id, timestamp) 
    VALUES (1, 1, 1, CURRENT_TIMESTAMP);
    -- Imagine secondary update queries logic here
COMMIT;


-- =======================================================
-- MODULE 4: PERFORMANCE & OPTIMIZATION
-- =======================================================

-- 1. Create Indexes
CREATE INDEX idx_votes_voter_id ON Votes(voter_id);
CREATE INDEX idx_votes_election_id ON Votes(election_id);
CREATE INDEX idx_voters_aadhaar ON Voters(aadhaar_no);
CREATE INDEX idx_voters_constituency ON Voters(constituency_id);


-- =======================================================
-- MODULE 5: ETL & DATA HANDLING
-- =======================================================

-- 1. Simulate Staging for Data Import
CREATE TABLE staging_voters (
    raw_name VARCHAR(150),
    raw_age INT,
    raw_gender VARCHAR(20),
    raw_aadhaar VARCHAR(15),
    raw_constituency VARCHAR(100)
);

-- 2. Deduplication and Aggregation Merge
INSERT INTO Voters (name, age, gender, aadhaar_no, constituency_id)
SELECT DISTINCT ON (raw_aadhaar)
    raw_name, raw_age, raw_gender, TRIM(raw_aadhaar), c.constituency_id
FROM staging_voters sv
JOIN Constituencies c ON sv.raw_constituency = c.name
WHERE LENGTH(TRIM(raw_aadhaar)) = 12
ON CONFLICT (aadhaar_no) DO NOTHING;

-- 3. Aggregation: Grouped Insights
SELECT c.name AS region, COUNT(v.voter_id) as total_voters
FROM Constituencies c
LEFT JOIN Voters v ON c.constituency_id = v.constituency_id
GROUP BY c.name;

SELECT c.party, COUNT(v.vote_id) AS total_valid_votes
FROM Candidates c
JOIN Votes v ON c.candidate_id = v.candidate_id
GROUP BY c.party
ORDER BY total_valid_votes DESC;


-- =======================================================
-- MODULE 7: ADVANCED FEATURE (FRAUD DETECTION)
-- =======================================================

-- Detect abnormal spikes in voting activity per hour
WITH VotingWindows AS (
    SELECT 
        c.constituency_id,
        c.name AS constituency_name,
        DATE_TRUNC('hour', v.timestamp) AS vote_hour,
        COUNT(v.vote_id) AS votes_cast_in_hour
    FROM Votes v
    JOIN Candidates cand ON v.candidate_id = cand.candidate_id
    JOIN Constituencies c ON cand.constituency_id = c.constituency_id
    GROUP BY c.constituency_id, c.name, vote_hour
)
SELECT 
    constituency_name,
    vote_hour,
    votes_cast_in_hour,
    CASE 
        WHEN votes_cast_in_hour > 1000 THEN 'HIGH ALERT: Spike Detected (Possible Bot/Fraud)'
        ELSE 'Normal Volume'
    END as fraud_alert_status
FROM VotingWindows;
