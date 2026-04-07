const express = require('express');
const cors = require('cors');

const app = express();

app.use(cors({ origin: true }));
app.use(express.json());

const INSTAGRAM_TOKEN_URL = process.env.INSTAGRAM_TOKEN_URL || 'https://api.instagram.com/oauth/access_token';

app.get('/health', (_req, res) => {
  res.json({ ok: true, service: 'perfx-railway-oauth' });
});

app.post('/exchange-token', async (req, res) => {
  const { code, redirect_uri } = req.body || {};
  const APP_ID = process.env.APP_ID;
  const APP_SECRET = process.env.APP_SECRET;

  if (!APP_ID || !APP_SECRET) {
    return res.status(500).json({ error: 'Missing APP_ID or APP_SECRET environment variables' });
  }

  if (!code || !redirect_uri) {
    return res.status(400).json({ error: 'code and redirect_uri are required' });
  }

  try {
    const body = new URLSearchParams({
      client_id: APP_ID,
      client_secret: APP_SECRET,
      grant_type: 'authorization_code',
      redirect_uri,
      code,
    });

    const igRes = await fetch(INSTAGRAM_TOKEN_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body,
    });

    const raw = await igRes.text();
    let parsed;

    try {
      parsed = JSON.parse(raw);
    } catch {
      parsed = { raw };
    }

    if (!igRes.ok) {
      return res.status(igRes.status).json({ error: 'Instagram token exchange failed', details: parsed });
    }

    return res.json(parsed);
  } catch (error) {
    return res.status(500).json({
      error: 'Unexpected exchange-token failure',
      message: error instanceof Error ? error.message : String(error),
    });
  }
});

const port = Number(process.env.PORT || 3000);
app.listen(port, () => {
  console.log(`PerfX OAuth backend listening on :${port}`);
});
