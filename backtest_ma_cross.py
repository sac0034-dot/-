"""
======================================================
日本株 移動平均クロス戦略 バックテスト
対象銘柄: トヨタ自動車 (7203.T)
======================================================

【必要なライブラリのインストール】
以下のコマンドをターミナルで実行してください:

    pip install yfinance matplotlib pandas numpy

======================================================
"""

import yfinance as yf
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
from datetime import datetime, timedelta

# ======================================================
# 設定パラメータ
# ======================================================
TICKER = "7203.T"           # トヨタ自動車のティッカーシンボル
SHORT_MA = 25               # 短期移動平均（日）
LONG_MA = 75                # 長期移動平均（日）
SHARES_PER_TRADE = 100      # 1回の取引株数（固定）
YEARS = 3                   # データ取得期間（年）

# ======================================================
# 1. データ取得
# ======================================================
print("=" * 50)
print("データを取得中...")

end_date = datetime.today()
start_date = end_date - timedelta(days=365 * YEARS)

# yfinanceでデータ取得
df = yf.download(TICKER, start=start_date.strftime("%Y-%m-%d"),
                 end=end_date.strftime("%Y-%m-%d"), auto_adjust=True)

# データが取得できたか確認
if df.empty:
    raise ValueError("データの取得に失敗しました。ネットワーク接続を確認してください。")

# 終値のみ使用（DataFrameがMultiIndexの場合に対応）
if isinstance(df.columns, pd.MultiIndex):
    close = df["Close"][TICKER]
else:
    close = df["Close"]

close = close.dropna()
print(f"取得期間: {close.index[0].date()} ～ {close.index[-1].date()}")
print(f"データ件数: {len(close)} 営業日")

# ======================================================
# 2. 移動平均の計算
# ======================================================
# 短期移動平均（25日）
ma_short = close.rolling(window=SHORT_MA).mean()
# 長期移動平均（75日）
ma_long = close.rolling(window=LONG_MA).mean()

# ======================================================
# 3. シグナル生成
# ======================================================
# 短期MAが長期MAより上なら 1（買い保有状態）、そうでなければ 0
signal = (ma_short > ma_long).astype(int)

# シグナルの変化点を検出
# +1: ゴールデンクロス（買いエントリー）
# -1: デッドクロス（売り・手仕舞い）
signal_change = signal.diff()

# ======================================================
# 4. バックテスト実行
# ======================================================
trades = []          # 取引履歴リスト
position = False     # 現在ポジションを持っているか
entry_price = 0      # 買いエントリー価格
entry_date = None    # 買いエントリー日

# 損益追跡用
cumulative_pnl = 0           # 累積損益（円）
daily_portfolio = []         # 日次ポートフォリオ価値（損益）

for i in range(len(close)):
    date = close.index[i]
    price = float(close.iloc[i])
    chg = float(signal_change.iloc[i]) if not pd.isna(signal_change.iloc[i]) else 0

    # ゴールデンクロス → 買いエントリー（ポジションなしの場合）
    if chg == 1 and not position:
        position = True
        entry_price = price
        entry_date = date

    # デッドクロス → 売り・手仕舞い（ポジションありの場合）
    elif chg == -1 and position:
        exit_price = price
        pnl = (exit_price - entry_price) * SHARES_PER_TRADE  # 損益（円）
        trades.append({
            "entry_date": entry_date,
            "exit_date": date,
            "entry_price": entry_price,
            "exit_price": exit_price,
            "pnl": pnl,
            "return_pct": (exit_price - entry_price) / entry_price * 100
        })
        cumulative_pnl += pnl
        position = False
        entry_price = 0
        entry_date = None

    # 日次の含み損益（ポジションを持っている場合）
    if position:
        unrealized = (price - entry_price) * SHARES_PER_TRADE
        daily_portfolio.append(cumulative_pnl + unrealized)
    else:
        daily_portfolio.append(cumulative_pnl)

# 最後にポジションが残っている場合は強制決済
if position:
    exit_price = float(close.iloc[-1])
    pnl = (exit_price - entry_price) * SHARES_PER_TRADE
    trades.append({
        "entry_date": entry_date,
        "exit_date": close.index[-1],
        "entry_price": entry_price,
        "exit_price": exit_price,
        "pnl": pnl,
        "return_pct": (exit_price - entry_price) / entry_price * 100
    })
    cumulative_pnl += pnl

# ======================================================
# 5. 成績サマリーの計算
# ======================================================
trades_df = pd.DataFrame(trades)
daily_pnl_series = pd.Series(daily_portfolio, index=close.index)

# 総取引回数
total_trades = len(trades_df)

# 勝率
if total_trades > 0:
    winning_trades = (trades_df["pnl"] > 0).sum()
    win_rate = winning_trades / total_trades * 100
else:
    winning_trades = 0
    win_rate = 0

# 最大ドローダウン（ピーク比で最も悪化した値）
rolling_max = daily_pnl_series.cummax()
drawdown = daily_pnl_series - rolling_max
max_drawdown = drawdown.min()  # 円

# 最終損益（%）
# 最初の買いエントリー価格を基準に計算
if total_trades > 0:
    initial_investment = trades_df.iloc[0]["entry_price"] * SHARES_PER_TRADE
    final_return_pct = cumulative_pnl / initial_investment * 100
else:
    final_return_pct = 0

# ======================================================
# 6. 成績サマリーをターミナルに表示
# ======================================================
print("\n" + "=" * 50)
print("【バックテスト成績サマリー】")
print("=" * 50)
print(f"銘柄         : {TICKER} (トヨタ自動車)")
print(f"戦略         : {SHORT_MA}日MA × {LONG_MA}日MA クロス")
print(f"テスト期間   : {close.index[0].date()} ～ {close.index[-1].date()}")
print("-" * 50)
print(f"総取引回数   : {total_trades} 回")
print(f"勝ち取引     : {winning_trades} 回")
print(f"勝率         : {win_rate:.1f} %")
print(f"最大ドローダウン: {max_drawdown:,.0f} 円")
print(f"累積損益     : {cumulative_pnl:,.0f} 円")
print(f"最終損益     : {final_return_pct:.2f} %")
print("=" * 50)

# 個別取引履歴
if total_trades > 0:
    print("\n【個別取引履歴】")
    print(f"{'#':>3}  {'エントリー':>12}  {'決済':>12}  {'買値':>8}  {'売値':>8}  {'損益(円)':>10}  {'損益(%)':>8}")
    print("-" * 70)
    for i, row in trades_df.iterrows():
        print(f"{i+1:>3}  {str(row['entry_date'].date()):>12}  "
              f"{str(row['exit_date'].date()):>12}  "
              f"{row['entry_price']:>8,.0f}  "
              f"{row['exit_price']:>8,.0f}  "
              f"{row['pnl']:>+10,.0f}  "
              f"{row['return_pct']:>+7.2f}%")

# ======================================================
# 7. グラフの描画
# ======================================================
fig, axes = plt.subplots(2, 1, figsize=(14, 10), facecolor="#f8f9fa")
fig.suptitle(f"移動平均クロス戦略 バックテスト\n{TICKER} (トヨタ自動車)  "
             f"{SHORT_MA}日MA × {LONG_MA}日MA",
             fontsize=14, fontweight="bold", y=0.98)

# --- 上段: 株価チャート + 移動平均 ---
ax1 = axes[0]
ax1.set_facecolor("#ffffff")
ax1.plot(close.index, close, label="株価（終値）", color="#333333",
         linewidth=1, alpha=0.8)
ax1.plot(ma_short.index, ma_short, label=f"{SHORT_MA}日移動平均",
         color="#e74c3c", linewidth=1.5)
ax1.plot(ma_long.index, ma_long, label=f"{LONG_MA}日移動平均",
         color="#3498db", linewidth=1.5)

# 買いシグナルと売りシグナルをプロット
for _, trade in trades_df.iterrows():
    ax1.axvline(x=trade["entry_date"], color="#27ae60", alpha=0.4,
                linewidth=1, linestyle="--")
    ax1.axvline(x=trade["exit_date"], color="#e74c3c", alpha=0.4,
                linewidth=1, linestyle="--")
    ax1.scatter(trade["entry_date"], trade["entry_price"],
                marker="^", color="#27ae60", s=100, zorder=5)
    ax1.scatter(trade["exit_date"], trade["exit_price"],
                marker="v", color="#e74c3c", s=100, zorder=5)

ax1.set_ylabel("株価 (円)", fontsize=11)
ax1.legend(loc="upper left", fontsize=9)
ax1.grid(True, alpha=0.3)
ax1.xaxis.set_major_formatter(mdates.DateFormatter("%Y-%m"))
ax1.xaxis.set_major_locator(mdates.MonthLocator(interval=3))
plt.setp(ax1.xaxis.get_majorticklabels(), rotation=45)

# --- 下段: 累積損益チャート ---
ax2 = axes[1]
ax2.set_facecolor("#ffffff")

# 損益が正なら緑、負なら赤で塗りつぶし
ax2.fill_between(daily_pnl_series.index, daily_pnl_series, 0,
                 where=(daily_pnl_series >= 0),
                 color="#27ae60", alpha=0.3, label="利益")
ax2.fill_between(daily_pnl_series.index, daily_pnl_series, 0,
                 where=(daily_pnl_series < 0),
                 color="#e74c3c", alpha=0.3, label="損失")
ax2.plot(daily_pnl_series.index, daily_pnl_series,
         color="#2c3e50", linewidth=1.5, label="累積損益")
ax2.axhline(y=0, color="#666666", linewidth=1, linestyle="-")

# 最終損益のアノテーション
ax2.annotate(f"最終損益: {cumulative_pnl:+,.0f}円 ({final_return_pct:+.2f}%)",
             xy=(daily_pnl_series.index[-1], cumulative_pnl),
             xytext=(-150, 20), textcoords="offset points",
             fontsize=10, fontweight="bold",
             color="#27ae60" if cumulative_pnl >= 0 else "#e74c3c",
             arrowprops=dict(arrowstyle="->", color="#666666"))

ax2.set_ylabel("累積損益 (円)", fontsize=11)
ax2.set_xlabel("日付", fontsize=11)
ax2.legend(loc="upper left", fontsize=9)
ax2.grid(True, alpha=0.3)
ax2.xaxis.set_major_formatter(mdates.DateFormatter("%Y-%m"))
ax2.xaxis.set_major_locator(mdates.MonthLocator(interval=3))
plt.setp(ax2.xaxis.get_majorticklabels(), rotation=45)

# レイアウト調整
plt.tight_layout()

# グラフを保存 & 表示
output_file = "backtest_result.png"
plt.savefig(output_file, dpi=150, bbox_inches="tight")
print(f"\nグラフを保存しました: {output_file}")
plt.show()
