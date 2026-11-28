"use client";

import { FormEvent, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";

export function AuthForm({
  mode,
  defaultRole = "customer",
}: {
  mode: "login" | "signup";
  defaultRole?: "customer" | "owner";
}) {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [name, setName] = useState("");
  const [role, setRole] = useState<"customer" | "owner">(defaultRole);
  const [busy, setBusy] = useState(false);
  const [resending, setResending] = useState(false);
  const [needsConfirmation, setNeedsConfirmation] = useState(false);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError("");
    setMessage("");
    setNeedsConfirmation(false);

    try {
      const supabase = createClient();

      if (mode === "signup") {
        const { error: signupError } = await supabase.auth.signUp({
          email: email.trim(),
          password,
          options: {
            data: { full_name: name.trim(), requested_role: role },
            emailRedirectTo: `${location.origin}/auth/callback`,
          },
        });

        if (signupError) throw signupError;
        setMessage(
          "Account created. Check your inbox (and spam folder) for the confirmation email before logging in.",
        );
      } else {
        const { error: loginError } = await supabase.auth.signInWithPassword({
          email: email.trim(),
          password,
        });

        if (loginError) {
          const code = "code" in loginError ? String(loginError.code) : "";
          const isUnconfirmed =
            code === "email_not_confirmed" ||
            loginError.message.toLowerCase().includes("email not confirmed");

          if (isUnconfirmed) setNeedsConfirmation(true);
          throw loginError;
        }

        location.href = "/dashboard";
      }
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : "Something went wrong. Please try again.",
      );
    } finally {
      setBusy(false);
    }
  }

  async function resendConfirmation() {
    if (!email.trim()) {
      setError("Enter your account email address first.");
      return;
    }

    setResending(true);
    setError("");
    setMessage("");

    try {
      const supabase = createClient();
      const { error: resendError } = await supabase.auth.resend({
        type: "signup",
        email: email.trim(),
        options: { emailRedirectTo: `${location.origin}/auth/callback` },
      });

      if (resendError) throw resendError;
      setNeedsConfirmation(false);
      setMessage(
        "A new confirmation email has been requested. Check your inbox and spam folder. If you recently requested one, wait for the email rate limit to expire before trying again.",
      );
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : "Could not resend the confirmation email. Please try again later.",
      );
    } finally {
      setResending(false);
    }
  }

  return (
    <form className="auth-form" onSubmit={submit}>
      {mode === "signup" && (
        <>
          <label>
            Full name
            <input
              required
              autoComplete="name"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Your full name"
            />
          </label>
          <label>
            Account type
            <select
              value={role}
              onChange={(e) => setRole(e.target.value as "customer" | "owner")}
            >
              <option value="customer">I want to rent a vehicle</option>
              <option value="owner">I want to list my vehicle</option>
            </select>
          </label>
        </>
      )}

      <label>
        Email address
        <input
          required
          type="email"
          autoComplete="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          placeholder="you@example.com"
        />
      </label>

      <label>
        Password
        <input
          required
          minLength={8}
          type="password"
          autoComplete={mode === "login" ? "current-password" : "new-password"}
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          placeholder="At least 8 characters"
        />
      </label>

      {error && <p className="form-error">{error}</p>}
      {message && <p className="form-success">{message}</p>}

      <button className="auth-submit" disabled={busy || resending}>
        {busy
          ? "Please wait…"
          : mode === "login"
            ? "Log in"
            : "Create account"}
      </button>

      {mode === "login" && needsConfirmation && (
        <button
          type="button"
          className="owner-btn"
          onClick={resendConfirmation}
          disabled={busy || resending}
        >
          {resending ? "Requesting email…" : "Resend confirmation email"}
        </button>
      )}

      <p className="auth-switch">
        {mode === "login" ? "New to EasyGo? " : "Already have an account? "}
        <Link href={mode === "login" ? "/signup" : "/login"}>
          {mode === "login" ? "Create an account" : "Log in"}
        </Link>
      </p>
    </form>
  );
}
