import { useState, type FormEvent } from "react";
const brandMarkUrl = new URL("../assets/omnibot-mark-128.png", import.meta.url).href;

interface LoginViewProps {
  initialToken: string;
  busy: boolean;
  error: string;
  onLogin: (token: string) => Promise<void>;
}

/**
 * Token sign-in for the local WebChat bridge.
 *
 * The token is the same server token the bridge prints on the device; it is
 * never stored in the URL. Errors are announced through a live region, and the
 * field keeps focus/selection while the request is in flight.
 */
export function LoginView({ initialToken, busy, error, onLogin }: LoginViewProps) {
  const [token, setToken] = useState(initialToken);

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const value = token.trim();
    if (value) void onLogin(value);
  }

  return (
    <main className="login-view">
      <section className="login-panel" aria-labelledby="login-title">
        <div className="login-brand">
          <img className="brand-mark" src={brandMarkUrl} alt="" aria-hidden="true" />
          <h1 id="login-title">OmniBot WebChat</h1>
          <p>Open your own agent workspace in the browser. Chat, history and run status stay on your device.</p>
        </div>
        <form className="login-form" onSubmit={submit}>
          <label htmlFor="token-input">Server token</label>
          <input
            id="token-input"
            name="token"
            type="password"
            autoComplete="current-password"
            spellCheck={false}
            aria-describedby="token-help"
            aria-invalid={error ? true : undefined}
            value={token}
            disabled={busy}
            onChange={(event) => setToken(event.target.value)}
            required
          />
          <button className="primary-button" type="submit" disabled={busy}>
            {busy ? "Connecting…" : "Connect"}
          </button>
        </form>
        <p className="login-footnote" id="token-help">
          Find the token in OmniBot under Settings → Web tools → WebChat.
        </p>
        <p className="form-error" role="alert">{error}</p>
      </section>
    </main>
  );
}
