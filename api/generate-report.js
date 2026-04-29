module.exports = async (req, res) => {
  const headers = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Content-Type': 'application/json',
  };

  if (req.method === 'OPTIONS') {
    return res.status(200).set(headers).send('');
  }

  if (req.method !== 'POST') {
    return res.status(405).set(headers).json({ error: 'Method not allowed' });
  }

  try {
    const { studentName, tone, gradeLevel, instrument } = req.body;

    if (!studentName || !tone) {
      return res.status(400).set(headers).json({ error: 'Missing required fields' });
    }

    const toneInstructions = {
      good: "Write in a positive, encouraging tone highlighting progress and strengths. Use celebratory language.",
      average: "Write in a balanced tone acknowledging both progress and areas to improve. Be constructive and specific.",
      needs_improvement: "Write constructively, clearly noting concerns and specific areas needing attention. Be gentle but honest."
    };

    const prompt = `You are an experienced music teacher writing a progress report for ${studentName}, a Grade ${gradeLevel} ${instrument} student at Eli's Learning Music School.

${toneInstructions[tone]}

Write a 3-4 paragraph professional progress report. Use proper paragraph structure. End with an encouraging closing. Do not use asterisks, markdown, or bullet points. Write as plain prose suitable for a printed document.

Report:`;

    const openRouterResponse = await fetch('https://openrouter.ai/api/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${process.env.OPENROUTER_API_KEY}`,
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://elis-learning.vercel.app',
        'X-Title': "Eli's Learning Music School",
      },
      body: JSON.stringify({
        model: 'google/gemini-2.0-flash-thinking-exp-01-21',
        messages: [{ role: 'user', content: prompt }],
        max_tokens: 600,
      }),
    });

    if (!openRouterResponse.ok) {
      const errText = await openRouterResponse.text();
      console.error('OpenRouter error:', errText);
      return res.status(502).set(headers).json({ error: 'Failed to generate report from AI service' });
    }

    const data = await openRouterResponse.json();
    const report = data.choices?.[0]?.message?.content?.trim();

    if (!report) {
      return res.status(502).set(headers).json({ error: 'Empty response from AI service' });
    }

    return res.status(200).set(headers).json({ report });

  } catch (err) {
    console.error('Function error:', err);
    return res.status(500).set(headers).json({ error: err.message || 'Internal server error' });
  }
};
