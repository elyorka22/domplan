const http = require('http');
const fs = require('fs');
const path = require('path');

loadEnvFile(path.join(__dirname, '.env'));

const PORT = Number(process.env.PORT || 8787);
const OPENAI_API_KEY = process.env.OPENAI_API_KEY || '';
const OPENAI_BASE_URL = (process.env.OPENAI_BASE_URL || 'https://api.openai.com/v1').replace(/\/$/, '');
const OPENAI_MODEL = process.env.OPENAI_MODEL || 'gpt-4o-mini';

const server = http.createServer(async (req, res) => {
  setCors(res);

  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    res.end();
    return;
  }

  if (req.method === 'GET' && req.url === '/health') {
    sendJson(res, 200, {
      ok: true,
      hasKey: OPENAI_API_KEY.length > 0,
      model: OPENAI_MODEL,
    });
    return;
  }

  if (req.method === 'POST' && req.url === '/generate') {
    try {
      const body = await readJson(req);
      const requestKey = String(body.apiKey || '').trim();
      const apiKey = requestKey || OPENAI_API_KEY;
      if (!apiKey) {
        sendJson(res, 503, {
          error: 'API key is missing. Add it in the app settings or in server/.env.',
        });
        return;
      }

      const brief = body.brief || {};
      const variants = await askModel(brief, Number(body.variants || 3), {
        apiKey,
        apiBaseUrl: String(body.apiBaseUrl || OPENAI_BASE_URL).replace(/\/$/, ''),
        apiModel: String(body.apiModel || OPENAI_MODEL),
      });
      sendJson(res, 200, { variants });
    } catch (error) {
      sendJson(res, 500, { error: String(error.message || error) });
    }
    return;
  }

  sendJson(res, 404, { error: 'Not found' });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`DomPlan AI server http://127.0.0.1:${PORT}`);
});

async function askModel(brief, variantCount, options) {
  const apiKey = options.apiKey;
  const apiBaseUrl = options.apiBaseUrl;
  const apiModel = options.apiModel;
  const prompt = [
    'Собери концептуальные планировки дома. Если floors больше 1, верни все этажи.',
    'Верни только JSON без markdown.',
    'Формат:',
    '{',
    '  "variants": [',
    '    {',
    '      "title": "string",',
    '      "widthM": 10.0,',
    '      "heightM": 12.0,',
    '      "floors": [',
    '        {',
    '          "floorNumber": 1,',
    '          "rooms": [',
    '            {"id":"hall","name":"Прихожая","type":"hall","x":0,"y":10.5,"width":10,"height":1.5}',
    '          ]',
    '        }',
    '      ]',
    '    }',
    '  ]',
    '}',
    'Правила:',
    '- координаты в метрах, origin сверху слева, x вправо, y вниз;',
    '- комнаты прямоугольники, без наложений, строго внутри footprint.points, если контур задан;',
    '- если есть footprint, используй его вершины и длины сторон в метрах, не заменяй контур прямоугольником;',
    '- типы: hall, living, kitchen, dining, bedroom, bathroom, office, storage, stairs;',
    '- должна быть прихожая у наружной стены на первом этаже;',
    '- если этажей больше одного, на каждом этаже должна быть лестница stairs в одних и тех же координатах;',
    '- жилые комнаты касаются наружной стены;',
    '- сумма площадей комнат близка к totalAreaM2 на каждом этаже;',
    '- кухня и санузлы по возможности рядом;',
    '- спальни не должны быть проходными.',
    `Нужно вариантов: ${variantCount}.`,
    `Бриф: ${JSON.stringify(brief)}`,
    brief.footprint
      ? `Контур дома в метрах: ${JSON.stringify(brief.footprint)}`
      : 'Контур не нарисован, можно взять прямоугольник по площади.',
    `Пожелания по комнатам: ${brief.prompt || ''}`,
    `Тип жилья: ${brief.houseType || 'apartment'}`,
    brief.plot
      ? `Участок частного дома: ${JSON.stringify(brief.plot)}`
      : 'Участок не задан.',
  ].join('\n');

  const response = await fetch(`${apiBaseUrl}/chat/completions`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model: apiModel,
      temperature: 0.4,
      response_format: { type: 'json_object' },
      messages: [
        {
          role: 'system',
          content:
            'You are an architectural layout assistant. Reply with a JSON object only. The plan is a concept, not a construction document.',
        },
        { role: 'user', content: prompt },
      ],
    }),
  });

  const payload = await response.json();
  if (!response.ok) {
    const message = payload.error && payload.error.message ? payload.error.message : 'OpenAI request failed';
    throw new Error(message);
  }

  const content = payload.choices && payload.choices[0] && payload.choices[0].message
    ? payload.choices[0].message.content
    : '';
  const parsed = JSON.parse(content);
  if (!Array.isArray(parsed.variants)) {
    throw new Error('Model returned JSON without variants');
  }
  return parsed.variants;
}

function setCors(res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
}

function sendJson(res, status, data) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(data));
}

function readJson(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    req.on('data', (chunk) => chunks.push(chunk));
    req.on('end', () => {
      try {
        const raw = Buffer.concat(chunks).toString('utf8') || '{}';
        resolve(JSON.parse(raw));
      } catch (error) {
        reject(error);
      }
    });
    req.on('error', reject);
  });
}

function loadEnvFile(filePath) {
  if (!fs.existsSync(filePath)) {
    return;
  }
  const text = fs.readFileSync(filePath, 'utf8');
  for (const line of text.split('\n')) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) {
      continue;
    }
    const index = trimmed.indexOf('=');
    if (index <= 0) {
      continue;
    }
    const key = trimmed.slice(0, index).trim();
    const value = trimmed.slice(index + 1).trim();
    if (!process.env[key]) {
      process.env[key] = value;
    }
  }
}
