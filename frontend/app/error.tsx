"use client";

import { useEffect } from "react";

export default function Error({ error, retry }: { error: unknown; retry: () => void }) {
  useEffect(() => {
    console.error(error);
  }, [error]);

  return (
    <>
      <div className="page-header">
        <h1>エラーが発生しました</h1>
      </div>
      <p>サーバーとの通信に失敗しました。バックエンド（Rails）が起動しているか確認してください。</p>
      <button type="button" className="button" onClick={() => retry()}>
        もう一度試す
      </button>
    </>
  );
}
