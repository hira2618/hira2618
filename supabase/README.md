# Supabase セキュリティ設定

## RLS (Row Level Security) について

### 問題
`rls_disabled_in_public` - publicスキーマのテーブルでRLSが無効になっており、
プロジェクトURLを知っている誰でもデータの読み取り・編集・削除が可能な状態でした。

### 解決方法

#### Supabase SQL Editor で実行する手順

1. [Supabase ダッシュボード](https://supabase.com/dashboard/project/rpuwtwuiucczyxvnmqnl/sql) を開く
2. `migrations/20260630000000_enable_rls.sql` の内容をコピー
3. SQL Editor に貼り付けて「Run」をクリック

#### 適用されるセキュリティポリシー

- **全テーブルのRLS有効化**: `ALTER TABLE ... ENABLE ROW LEVEL SECURITY`
- **認証済みユーザーのみアクセス可能**: ログインしたユーザーのみSELECT/INSERT/UPDATE/DELETEが可能
- **匿名アクセスの自動ブロック**: 未ログインユーザーはデータにアクセス不可

#### 適用後の確認

SQL Editor で以下を実行してRLSが有効になっていることを確認:

```sql
SELECT schemaname, tablename, rowsecurity AS rls_enabled
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;
```

`rls_enabled` が `true` になっていれば修正完了です。

### カスタマイズ

テーブルごとに細かいアクセス制御が必要な場合は、ポリシーを変更してください。

例: ユーザーが自分のデータのみ参照できるようにする場合:
```sql
-- user_id カラムがある場合
CREATE POLICY "自分のデータのみ参照" ON public.your_table
FOR SELECT TO authenticated
USING (auth.uid() = user_id);
```
