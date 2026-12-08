import { type NextRequest, NextResponse } from "next/server";

// BASIC_AUTH_USER と BASIC_AUTH_PASSWORD を設定すると、すべての画面にベーシック認証をかける。
// 公開URLでは家族以外がアプリ（とAIの提案＝Claude APIの料金）を使えないようにする。未設定なら（開発）認証しない
const USER = process.env.BASIC_AUTH_USER;
const PASSWORD = process.env.BASIC_AUTH_PASSWORD;

export function proxy(request: NextRequest) {
  if (!USER || !PASSWORD) return NextResponse.next();

  if (isAuthorized(request.headers.get("authorization"), USER, PASSWORD)) {
    return NextResponse.next();
  }

  return new NextResponse("認証が必要です", {
    status: 401,
    headers: { "WWW-Authenticate": 'Basic realm="dinner", charset="UTF-8"' },
  });
}

function isAuthorized(header: string | null, user: string, password: string) {
  if (!header?.startsWith("Basic ")) return false;

  let decoded: string;
  try {
    decoded = new TextDecoder().decode(Uint8Array.from(atob(header.slice(6)), (c) => c.charCodeAt(0)));
  } catch {
    return false;
  }

  const separator = decoded.indexOf(":");
  if (separator < 0) return false;
  return safeEqual(decoded.slice(0, separator), user) && safeEqual(decoded.slice(separator + 1), password);
}

// 文字列の比較にかかる時間から、どこまで合っているかを推測されないようにする
function safeEqual(a: string, b: string) {
  const length = Math.max(a.length, b.length);
  let diff = a.length ^ b.length;
  for (let i = 0; i < length; i++) diff |= (a.charCodeAt(i) || 0) ^ (b.charCodeAt(i) || 0);
  return diff === 0;
}

export const config = {
  // ビルド済みの静的ファイルとファビコンは除く
  matcher: ["/((?!_next/static|_next/image|favicon.ico).*)"],
};
