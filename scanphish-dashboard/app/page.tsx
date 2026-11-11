"use client";

import { useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";

interface PublicLink {
  id: number;
  url: string;
  domain?: string | null;
  verdict: string;
  confidence?: number | null;
  submitted_by: string;
  created_at: string;
}

export default function Home() {
  const [links, setLinks] = useState<PublicLink[]>([]);
  const [loading, setLoading] = useState(true);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [searchTerm, setSearchTerm] = useState("");
  const [isLive, setIsLive] = useState(false);
  const [todayStr, setTodayStr] = useState("");
  const [showExtensionModal, setShowExtensionModal] = useState(false);

  useEffect(() => {
    setTodayStr(new Date().toISOString().slice(0, 10));
  }, []);

  useEffect(() => {
    // 1. Fetch initial data from Supabase
    const fetchLinks = async () => {
      try {
        const { data, error } = await supabase
          .from("public_links")
          .select("*")
          .order("created_at", { ascending: false })
          .limit(100);

        if (error) {
          console.error("Error fetching public links:", error.message);
          setErrorMessage(error.message);
        } else if (data) {
          setLinks(data as PublicLink[]);
        }
      } catch (err: any) {
        console.error("Unexpected fetch error:", err);
        setErrorMessage(err?.message || "Failed to connect to Supabase");
      } finally {
        setLoading(false);
      }
    };

    fetchLinks();

    // 2. Subscribe to Realtime INSERTS
    const channel = supabase
      .channel("realtime-public-links")
      .on(
        "postgres_changes",
        {
          event: "INSERT",
          schema: "public",
          table: "public_links",
        },
        (payload) => {
          const newLink = payload.new as PublicLink;
          setLinks((prev) => [newLink, ...prev]);
        }
      )
      .subscribe((status) => {
        if (status === "SUBSCRIBED") {
          setIsLive(true);
        }
      });

    return () => {
      supabase.removeChannel(channel);
    };
  }, []);

  // Stats counters
  const totalThreats = links.length;
  const totalPhish = links.filter(
    (l) => l.verdict?.toLowerCase() === "phishing"
  ).length;
  const threatsToday = todayStr
    ? links.filter((l) => {
        try {
          return new Date(l.created_at).toISOString().slice(0, 10) === todayStr;
        } catch {
          return false;
        }
      }).length
    : 0;
  const targetDomains = new Set(
    links.map((l) => l.domain).filter(Boolean)
  ).size;

  // Filter links by search query
  const filteredLinks = links.filter((item) => {
    const q = searchTerm.toLowerCase();
    return (
      item.url.toLowerCase().includes(q) ||
      (item.domain && item.domain.toLowerCase().includes(q)) ||
      item.id.toString().includes(q)
    );
  });

  const formatDate = (dateString: string) => {
    try {
      const date = new Date(dateString);
      return date.toLocaleDateString("en-GB", {
        day: "2-digit",
        month: "short",
        year: "numeric",
        hour: "2-digit",
        minute: "2-digit",
      });
    } catch {
      return dateString;
    }
  };

  return (
    <div className="min-h-screen bg-slate-50 text-slate-800">
      {/* Top Navigation Bar */}
      <header className="bg-slate-900 text-white border-b border-slate-800 py-3.5 px-4 sm:px-8">
        <div className="max-w-7xl mx-auto flex flex-col sm:flex-row sm:items-center justify-between gap-2.5">
          <div className="flex items-center gap-3">
            <div>
              <h1 className="text-lg sm:text-xl font-bold tracking-tight">ScanPhish</h1>
              <p className="text-[11px] sm:text-xs text-slate-400">
                Community Phishing & Scam Threat Intelligence
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2 self-start sm:self-auto">
            <span
              className={`inline-block w-2.5 h-2.5 rounded-full ${
                isLive ? "bg-emerald-400 animate-pulse" : "bg-amber-400"
              }`}
            />
            <span className="text-xs font-medium text-slate-300">
              {isLive ? "Live Realtime Connected" : "Connecting..."}
            </span>
          </div>
        </div>
      </header>

      {/* Main Content Area */}
      <main className="max-w-7xl mx-auto py-5 sm:py-8 px-4 sm:px-8">
        {/* Banner Card */}
        <div className="bg-white rounded-xl border border-slate-200 p-4 sm:p-6 shadow-sm mb-5">
          <h2 className="text-xl sm:text-2xl font-extrabold text-slate-900 mb-1.5 leading-snug">
            Stay Alert. Spot the Phish.
          </h2>
          <p className="text-xs sm:text-sm text-slate-600 mb-4 max-w-2xl leading-relaxed">
            Every phishing link detected by ScanPhish users is broadcasted here in
            real-time to protect the community.
          </p>

          {/* Search bar with explicit placeholder styling & icon */}
          <div className="relative max-w-md w-full">
            <div className="absolute inset-y-0 left-0 pl-3.5 flex items-center pointer-events-none text-slate-400">
              <svg
                className="w-4 h-4"
                fill="none"
                stroke="currentColor"
                strokeWidth="2"
                viewBox="0 0 24 24"
              >
                <path
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"
                />
              </svg>
            </div>
            <input
              type="text"
              placeholder="Search by URL, domain, or ID..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="w-full text-xs sm:text-sm pl-10 pr-4 py-2.5 rounded-lg border border-slate-300 bg-white text-slate-900 placeholder:text-slate-400 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500 shadow-sm transition"
            />
          </div>
        </div>

        {/* Stats Summary Cards */}
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 sm:gap-4 mb-5">
          <div className="bg-white rounded-xl border border-slate-200 p-4 sm:p-5 shadow-sm flex items-center gap-3.5">
            <div className="w-11 h-11 sm:w-12 sm:h-12 rounded-xl bg-red-50 border border-red-100 flex items-center justify-center text-xl sm:text-2xl shrink-0">
              🚨
            </div>
            <div>
              <p className="text-[11px] sm:text-xs font-semibold text-slate-500 uppercase tracking-wider">
                Total Phish Detected
              </p>
              <h4 className="text-xl sm:text-2xl font-extrabold text-slate-900 mt-0.5">
                {totalPhish}
                <span className="text-xs font-normal text-slate-400 ml-1.5">
                  / {totalThreats} threats
                </span>
              </h4>
            </div>
          </div>

          <div className="bg-white rounded-xl border border-slate-200 p-4 sm:p-5 shadow-sm flex items-center gap-3.5">
            <div className="w-11 h-11 sm:w-12 sm:h-12 rounded-xl bg-amber-50 border border-amber-100 flex items-center justify-center text-xl sm:text-2xl shrink-0">
              ⚡
            </div>
            <div>
              <p className="text-[11px] sm:text-xs font-semibold text-slate-500 uppercase tracking-wider">
                Threats Detected Today
              </p>
              <h4 className="text-xl sm:text-2xl font-extrabold text-slate-900 mt-0.5">
                {threatsToday}
              </h4>
            </div>
          </div>

          <div className="bg-white rounded-xl border border-slate-200 p-4 sm:p-5 shadow-sm flex items-center gap-3.5">
            <div className="w-11 h-11 sm:w-12 sm:h-12 rounded-xl bg-blue-50 border border-blue-100 flex items-center justify-center text-xl sm:text-2xl shrink-0">
              🌐
            </div>
            <div>
              <p className="text-[11px] sm:text-xs font-semibold text-slate-500 uppercase tracking-wider">
                Target Domains
              </p>
              <h4 className="text-xl sm:text-2xl font-extrabold text-slate-900 mt-0.5">
                {targetDomains}
                <span className="text-xs font-normal text-slate-400 ml-1.5">
                  unique hosts
                </span>
              </h4>
            </div>
          </div>
        </div>

        {/* ScanPhish Browser Extension Announcement Banner */}
        <div className="bg-gradient-to-r from-slate-900 via-blue-950 to-slate-900 text-white rounded-xl p-4 sm:p-5 shadow-sm mb-5 border border-slate-800 flex flex-col md:flex-row md:items-center justify-between gap-4">
          <div className="flex items-start gap-3.5">
            <div className="w-10 h-10 rounded-lg bg-blue-600/20 border border-blue-500/30 flex items-center justify-center text-xl shrink-0">
              🛡️
            </div>
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <h3 className="text-sm sm:text-base font-bold text-white">
                  Active Laptop Protection: ScanPhish Browser Extension
                </h3>
                <span className="bg-blue-500/20 text-blue-300 text-[10px] font-semibold px-2 py-0.5 rounded-full border border-blue-500/30">
                  Chrome & Edge • Manifest V3
                </span>
              </div>
              <p className="text-xs sm:text-sm text-slate-300 mt-1 max-w-2xl leading-relaxed">
                Block phishing links automatically before your browser can open them. Real-time protection connected directly to our community threat database.
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2.5 self-start md:self-auto shrink-0">
            <button
              onClick={() => setShowExtensionModal(true)}
              className="inline-flex items-center justify-center gap-1.5 bg-blue-600 hover:bg-blue-500 text-white px-3.5 py-2 rounded-lg font-semibold text-xs sm:text-sm transition shadow-sm"
            >
              <svg
                className="w-4 h-4"
                fill="none"
                stroke="currentColor"
                strokeWidth="2"
                viewBox="0 0 24 24"
              >
                <path
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  d="M13 16h-1v-4h-1m1-4h.01M21 12a9 9 0 11-18 0 9 9 0 0118 0z"
                />
              </svg>
              How to Install
            </button>
            <a
              href="https://github.com/lyanmaskuri/scanphish-backend/tree/main/scanphish-extension"
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center justify-center gap-1.5 bg-slate-800 hover:bg-slate-700 text-slate-200 border border-slate-700 px-3.5 py-2 rounded-lg font-semibold text-xs sm:text-sm transition shadow-sm"
            >
              GitHub Source
              <svg
                className="w-3.5 h-3.5 text-slate-400"
                fill="none"
                stroke="currentColor"
                strokeWidth="2"
                viewBox="0 0 24 24"
              >
                <path
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  d="M10 6H6a2 2 0 00-2 2v10a2 2 0 002 2h10a2 2 0 002-2v-4M14 4h6m0 0v6m0-6L10 14"
                />
              </svg>
            </a>
          </div>
        </div>

        {/* Submissions Section Header */}
        <div className="flex items-center justify-between mb-3 px-1">
          <div>
            <h3 className="text-base sm:text-lg font-bold text-slate-900">Recent Submissions</h3>
            <p className="text-[11px] sm:text-xs text-slate-500">
              Showing {filteredLinks.length} verified threats
            </p>
          </div>
          <span className="text-[11px] text-slate-400 sm:hidden">
            Scroll horizontally ↔
          </span>
        </div>

        {/* Realtime Table with Responsive Horizontal Scroll */}
        <div className="bg-white rounded-xl border border-slate-200 shadow-sm overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full min-w-[560px] text-left border-collapse text-xs sm:text-sm">
              <thead>
                <tr className="bg-slate-100 border-b border-slate-200 text-[11px] sm:text-xs font-semibold text-slate-600 uppercase tracking-wider">
                  <th className="py-2.5 px-3.5 w-16">ID</th>
                  <th className="py-2.5 px-3.5 min-w-[260px]">Suspected URL</th>
                  <th className="py-2.5 px-3.5 w-32">Verdict</th>
                  <th className="py-2.5 px-3.5 text-right pr-4">Detected At</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {loading ? (
                  <tr>
                    <td colSpan={4} className="py-12 text-center text-slate-400">
                      Loading submissions from database...
                    </td>
                  </tr>
                ) : errorMessage ? (
                  <tr>
                    <td colSpan={4} className="py-12 text-center text-red-500 font-medium">
                      ⚠️ Database Error: {errorMessage}
                      <p className="text-xs text-slate-500 mt-1 font-normal">
                        Pastikan Row Level Security (RLS) di Supabase ada policy SELECT untuk table public_links.
                      </p>
                    </td>
                  </tr>
                ) : filteredLinks.length === 0 ? (
                  <tr>
                    <td colSpan={4} className="py-12 text-center text-slate-400">
                      No submissions found. New phishing links will appear here live!
                    </td>
                  </tr>
                ) : (
                  filteredLinks.map((item) => {
                    const isPhishing =
                      item.verdict?.toLowerCase() === "phishing";
                    const isSuspicious =
                      item.verdict?.toLowerCase() === "suspicious";

                    return (
                      <tr
                        key={item.id}
                        className="hover:bg-slate-50 transition-colors"
                      >
                        <td className="py-3 px-3.5 font-mono font-bold text-blue-600 whitespace-nowrap">
                          #{item.id}
                        </td>
                        <td className="py-3 px-3.5 min-w-[260px]">
                          <span
                            className="font-mono text-slate-800 break-all select-all hover:text-blue-700 text-xs sm:text-sm leading-relaxed"
                            title={item.url}
                          >
                            {item.url}
                          </span>
                        </td>
                        <td className="py-3 px-3.5 whitespace-nowrap">
                          <span
                            className={`inline-block px-2.5 py-1 rounded text-[11px] sm:text-xs font-bold uppercase tracking-wider whitespace-nowrap ${
                              isPhishing
                                ? "bg-red-100 text-red-700 border border-red-200"
                                : isSuspicious
                                ? "bg-amber-100 text-amber-800 border border-amber-200"
                                : "bg-emerald-100 text-emerald-800 border border-emerald-200"
                            }`}
                          >
                            {item.verdict}
                          </span>
                        </td>
                        <td className="py-3 px-3.5 text-[11px] sm:text-xs text-slate-500 whitespace-nowrap text-right pr-4">
                          {formatDate(item.created_at)}
                        </td>
                      </tr>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>
        </div>
      </main>

      {/* Extension Installation Guide Modal */}
      {showExtensionModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-fade-in">
          <div className="bg-white rounded-2xl max-w-lg w-full p-6 shadow-2xl border border-slate-200 relative">
            <button
              onClick={() => setShowExtensionModal(false)}
              className="absolute top-4 right-4 text-slate-400 hover:text-slate-600 p-1.5 rounded-lg hover:bg-slate-100 transition"
              aria-label="Close"
            >
              <svg className="w-5 h-5" fill="none" stroke="currentColor" strokeWidth="2" viewBox="0 0 24 24">
                <path strokeLinecap="round" strokeLinejoin="round" d="M6 18L18 6M6 6l12 12" />
              </svg>
            </button>

            <div className="flex items-center gap-3 mb-4">
              <div className="w-10 h-10 rounded-xl bg-blue-100 text-blue-700 flex items-center justify-center text-xl shrink-0">
                🛡️
              </div>
              <div>
                <h3 className="text-lg font-bold text-slate-900">Install ScanPhish Extension</h3>
                <p className="text-xs text-slate-500">Real-time Phishing Blocker for Chrome & Edge</p>
              </div>
            </div>

            <p className="text-xs sm:text-sm text-slate-600 mb-4 leading-relaxed">
              ScanPhish protects your laptop by intercepting phishing and scam URLs before the browser loads them.
            </p>

            <div className="space-y-3 mb-6 text-xs sm:text-sm">
              <div className="flex gap-3 items-start p-3 rounded-lg bg-slate-50 border border-slate-200">
                <span className="w-6 h-6 rounded-full bg-blue-600 text-white font-bold text-xs flex items-center justify-center shrink-0 mt-0.5">
                  1
                </span>
                <div>
                  <p className="font-semibold text-slate-800">Open Extensions Settings</p>
                  <p className="text-slate-500 text-xs mt-0.5">
                    Navigate to <code className="bg-slate-200 px-1.5 py-0.5 rounded text-slate-800 font-mono">chrome://extensions</code> in Google Chrome or <code className="bg-slate-200 px-1.5 py-0.5 rounded text-slate-800 font-mono">edge://extensions</code> in Microsoft Edge.
                  </p>
                </div>
              </div>

              <div className="flex gap-3 items-start p-3 rounded-lg bg-slate-50 border border-slate-200">
                <span className="w-6 h-6 rounded-full bg-blue-600 text-white font-bold text-xs flex items-center justify-center shrink-0 mt-0.5">
                  2
                </span>
                <div>
                  <p className="font-semibold text-slate-800">Enable Developer Mode</p>
                  <p className="text-slate-500 text-xs mt-0.5">
                    Toggle on the <strong>Developer mode</strong> switch at the top-right corner of the extensions page.
                  </p>
                </div>
              </div>

              <div className="flex gap-3 items-start p-3 rounded-lg bg-slate-50 border border-slate-200">
                <span className="w-6 h-6 rounded-full bg-blue-600 text-white font-bold text-xs flex items-center justify-center shrink-0 mt-0.5">
                  3
                </span>
                <div>
                  <p className="font-semibold text-slate-800">Load Unpacked Extension</p>
                  <p className="text-slate-500 text-xs mt-0.5">
                    Click <strong>Load unpacked</strong> and select the <code className="bg-slate-200 px-1.5 py-0.5 rounded text-slate-800 font-mono">scanphish-extension</code> folder from the project directory.
                  </p>
                </div>
              </div>
            </div>

            <div className="flex items-center justify-end gap-3 pt-2 border-t border-slate-100">
              <a
                href="https://github.com/lyanmaskuri/scanphish-backend/tree/main/scanphish-extension"
                target="_blank"
                rel="noopener noreferrer"
                className="text-xs font-semibold text-blue-600 hover:text-blue-700 underline"
              >
                View Repository Files &rarr;
              </a>
              <button
                onClick={() => setShowExtensionModal(false)}
                className="bg-slate-900 hover:bg-slate-800 text-white text-xs font-semibold px-4 py-2 rounded-lg transition"
              >
                Got It
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
