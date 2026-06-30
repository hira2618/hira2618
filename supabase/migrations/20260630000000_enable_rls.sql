-- ============================================================
-- RLS (Row Level Security) 有効化マイグレーション
-- プロジェクト: 武蔵野CRM (rpuwtwuiucczyxvnmqnl)
-- 作成日: 2026-06-30
-- ============================================================
-- 目的: publicスキーマの全テーブルにRLSを有効化し、
--       不正アクセスからデータを保護する

-- ============================================================
-- STEP 1: 全テーブルのRLS有効化
-- ============================================================
-- このスクリプトをSupabase SQL Editorで実行してください
-- https://supabase.com/dashboard/project/rpuwtwuiucczyxvnmqnl/sql

DO $$
DECLARE
  tbl RECORD;
BEGIN
  FOR tbl IN
    SELECT tablename
    FROM pg_tables
    WHERE schemaname = 'public'
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY;', tbl.tablename);
    RAISE NOTICE 'RLS enabled on table: %', tbl.tablename;
  END LOOP;
END;
$$;

-- ============================================================
-- STEP 2: 認証済みユーザー向けポリシーの作成
-- ============================================================
-- CRMシステムとして、ログイン済みユーザーのみがデータにアクセスできるようにします

DO $$
DECLARE
  tbl RECORD;
  policy_name TEXT;
BEGIN
  FOR tbl IN
    SELECT tablename
    FROM pg_tables
    WHERE schemaname = 'public'
  LOOP
    -- 既存のポリシーと重複しないようにチェック

    -- SELECT ポリシー: 認証済みユーザーは全レコードを参照可能
    policy_name := tbl.tablename || '_select_authenticated';
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public'
        AND tablename = tbl.tablename
        AND policyname = policy_name
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON public.%I FOR SELECT TO authenticated USING (true);',
        policy_name, tbl.tablename
      );
    END IF;

    -- INSERT ポリシー: 認証済みユーザーはレコードを追加可能
    policy_name := tbl.tablename || '_insert_authenticated';
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public'
        AND tablename = tbl.tablename
        AND policyname = policy_name
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON public.%I FOR INSERT TO authenticated WITH CHECK (true);',
        policy_name, tbl.tablename
      );
    END IF;

    -- UPDATE ポリシー: 認証済みユーザーはレコードを更新可能
    policy_name := tbl.tablename || '_update_authenticated';
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public'
        AND tablename = tbl.tablename
        AND policyname = policy_name
      ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON public.%I FOR UPDATE TO authenticated USING (true);',
        policy_name, tbl.tablename
      );
    END IF;

    -- DELETE ポリシー: 認証済みユーザーはレコードを削除可能
    policy_name := tbl.tablename || '_delete_authenticated';
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public'
        AND tablename = tbl.tablename
        AND policyname = policy_name
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON public.%I FOR DELETE TO authenticated USING (true);',
        policy_name, tbl.tablename
      );
    END IF;

    RAISE NOTICE 'Policies created for table: %', tbl.tablename;
  END LOOP;
END;
$$;

-- ============================================================
-- STEP 3: 匿名アクセスの明示的な拒否を確認
-- ============================================================
-- anon ロール（未認証ユーザー）がアクセスできないことを確認
-- 上記でRLSを有効にし認証済みユーザーのみのポリシーを作成したため、
-- anonロールは自動的にブロックされます

-- ============================================================
-- 確認クエリ: 適用後にこのクエリを実行して状態を確認してください
-- ============================================================
SELECT
  schemaname,
  tablename,
  rowsecurity AS rls_enabled
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;
