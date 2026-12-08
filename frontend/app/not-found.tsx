import Link from "next/link";

export default function NotFound() {
  return (
    <>
      <div className="page-header">
        <h1>ページが見つかりません</h1>
      </div>
      <p>
        <Link href="/">今夜の晩ごはんへ戻る</Link>
      </p>
    </>
  );
}
