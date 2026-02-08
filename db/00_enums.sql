-- PilotX1 — Stage 1: Database infrastructure
-- ENUM types (run first)

-- User role
CREATE TYPE user_role AS ENUM ('student', 'instructor', 'admin');

-- Question type
CREATE TYPE question_type AS ENUM ('multiple_choice', 'true_false', 'open');

-- Attempt source (practice / exam simulation)
CREATE TYPE attempt_source AS ENUM ('practice', 'exam');

-- Subscription status
CREATE TYPE subscription_status AS ENUM ('trialing', 'active', 'canceled', 'past_due');

-- AI interaction type
CREATE TYPE ai_interaction_type AS ENUM ('explanation', 'quiz', 'study_plan');
