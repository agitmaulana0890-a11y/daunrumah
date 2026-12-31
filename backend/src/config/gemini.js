import { GoogleGenAI, Type } from '@google/genai';
import dotenv from 'dotenv';
import { AppError } from '../middlewares/errorHandler.js';

dotenv.config();

const GEMINI_MODEL = process.env.GEMINI_MODEL || 'gemini-2.5-flash';

let cachedClient = null;

function getGeminiClient() {
  if (cachedClient) return cachedClient;
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    throw new AppError(500, 'GEMINI_API_KEY belum dikonfigurasi pada environment server.', 'GEMINI_CONFIG_ERROR');
  }
  cachedClient = new GoogleGenAI({ apiKey });
  return cachedClient;
}

/**
 * Invokes Gemini 2.5 Flash with strict JSON schema output.
 * Supports text-only or multimodal (image + prompt) requests.
 */
export async function generateStructuredJson({
  prompt,
  schema,
  imageBuffer = null,
  mimeType = null,
  systemInstruction = null,
  temperature = 0.2
}) {
  const ai = getGeminiClient();

  const contents = [];
  if (imageBuffer && mimeType) {
    contents.push({
      inlineData: {
        mimeType,
        data: imageBuffer.toString('base64')
      }
    });
  }
  contents.push(prompt);

  const config = {
    responseMimeType: 'application/json',
    responseSchema: schema,
    temperature
  };

  if (systemInstruction) {
    config.systemInstruction = systemInstruction;
  }

  let response;
  try {
    response = await ai.models.generateContent({
      model: GEMINI_MODEL,
      contents,
      config
    });
  } catch (err) {
    throw new AppError(
      502,
      `Gagal berkomunikasi dengan Google Gemini AI: ${err.message}`,
      'GEMINI_UPSTREAM_ERROR'
    );
  }

  const rawText = response?.text;
  if (!rawText) {
    throw new AppError(502, 'Gemini AI mengembalikan respons kosong.', 'GEMINI_EMPTY_RESPONSE');
  }

  try {
    return JSON.parse(rawText);
  } catch (parseErr) {
    throw new AppError(
      502,
      'Respons JSON dari Gemini AI tidak valid.',
      'GEMINI_INVALID_JSON',
      { rawText }
    );
  }
}

export { Type, GEMINI_MODEL };
