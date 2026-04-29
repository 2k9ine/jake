exports.handler = async (event) => {
  const headers = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Content-Type': 'application/json',
  };

  if (event.httpMethod === 'OPTIONS') {
    return { statusCode: 200, headers, body: '' };
  }

  try {
    const { studentName, tone, gradeLevel, instrument } = JSON.parse(event.body);

    if (!studentName || !tone) {
      return { statusCode: 400, headers, body: JSON.stringify({ error: 'Missing required fields' }) };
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
        'HTTP-Referer': 'https://elis-learning.netlify.app',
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
      return {
        statusCode: 502,
        headers,
        body: JSON.stringify({ error: 'Failed to generate report from AI service' })
      };
    }

    const data = await openRouterResponse.json();
    const report = data.choices?.[0]?.message?.content?.trim();

    if (!report) {
      return {
        statusCode: 502,
        headers,
        body: JSON.stringify({ error: 'Empty response from AI service' })
      };
    }

    return {
      statusCode: 200,
      headers,
      body: JSON.stringify({ report })
    };

  } catch (err) {
    console.error('Function error:', err);
    return {
      statusCode: 500,
      headers,
      body: JSON.stringify({ error: err.message || 'Internal server error' })
    };
  }
};
