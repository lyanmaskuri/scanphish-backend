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

        {/* Submissions Section Header */}
        <div className="flex items-center justify-between mb-3 px-1">
          <div>
            <h3 className="text-base sm:text-lg font-bold text-slate-900">Recent Submissions</h3>
            <p className="text-[11px] sm:text-xs text-slate-500">
              Showing {filteredLinks.length} verified threats
            </p>
          </div>
        </div>

        {/* Mobile View: Clean Stacked Cards (Zero Horizontal Scroll!) */}
        <div className="md:hidden space-y-3">
          {loading ? (
            <div className="bg-white rounded-xl border border-slate-200 p-8 text-center text-slate-400 text-xs">
              Loading submissions from database...
            </div>
          ) : errorMessage ? (
            <div className="bg-white rounded-xl border border-red-200 p-4 text-center text-red-600 text-xs">
              ⚠️ Database Error: {errorMessage}
            </div>
          ) : filteredLinks.length === 0 ? (
            <div className="bg-white rounded-xl border border-slate-200 p-8 text-center text-slate-400 text-xs">
              No submissions found. New phishing links will appear here live!
            </div>
          ) : (
            filteredLinks.map((item) => {
              const isPhishing = item.verdict?.toLowerCase() === "phishing";
              const isSuspicious = item.verdict?.toLowerCase() === "suspicious";

              return (
                <div
                  key={item.id}
                  className="bg-white rounded-xl border border-slate-200 p-3.5 shadow-xs space-y-2.5 transition-all hover:border-slate-300"
                >
                  {/* Top row: ID and Verdict Badge */}
                  <div className="flex items-center justify-between gap-2">
                    <span className="font-mono font-bold text-blue-600 text-xs bg-blue-50 px-2 py-0.5 rounded border border-blue-100">
                      #{item.id}
                    </span>
                    <span
                      className={`inline-block px-2 py-0.5 rounded text-[10px] font-bold uppercase tracking-wider ${
                        isPhishing
                          ? "bg-red-100 text-red-700 border border-red-200"
                          : isSuspicious
                          ? "bg-amber-100 text-amber-800 border border-amber-200"
                          : "bg-emerald-100 text-emerald-800 border border-emerald-200"
                      }`}
                    >
                      {item.verdict}
                    </span>
                  </div>

                  {/* URL cleanly wrapped without horizontal overflow */}
                  <div className="font-mono text-xs text-slate-800 break-all select-all leading-relaxed bg-slate-50 p-2.5 rounded-lg border border-slate-100">
                    {item.url}
                  </div>

                  {/* Bottom row: Detected timestamp */}
                  <div className="flex items-center justify-between text-[11px] text-slate-400 pt-0.5">
                    <span>Detected</span>
                    <span className="font-medium text-slate-600">
                      {formatDate(item.created_at)}
                    </span>
                  </div>
                </div>
              );
            })
          )}
        </div>

        {/* Desktop View: Full Data Table (Visible on md screens and above) */}
        <div className="hidden md:block bg-white rounded-xl border border-slate-200 shadow-sm overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse text-xs sm:text-sm">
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
    </div>
  );
}
