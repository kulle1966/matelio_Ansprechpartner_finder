# vLLM API Nutzungsbeispiele

## 🌐 OpenAI-kompatible Endpoints

vLLM bietet eine vollständig OpenAI-kompatible REST API:
- `/v1/completions` - Text Completion
- `/v1/chat/completions` - Chat Completion
- `/v1/models` - Verfügbare Modelle
- `/health` - Health Check

---

## 📝 PowerShell Beispiele

### 1. Chat Completion (Empfohlen)

```powershell
$baseUrl = "http://<VLLM_SERVICE_IP>:8000"

$body = @{
    model = "meta-llama/Llama-3.1-8B-Instruct"
    messages = @(
        @{
            role = "system"
            content = "Du bist ein hilfreicher deutscher Assistent."
        }
        @{
            role = "user"
            content = "Erkläre mir Quantencomputing in einfachen Worten."
        }
    )
    max_tokens = 200
    temperature = 0.7
    top_p = 0.9
} | ConvertTo-Json -Depth 10

$response = Invoke-RestMethod -Uri "$baseUrl/v1/chat/completions" `
                              -Method POST `
                              -ContentType "application/json" `
                              -Body $body

Write-Host $response.choices[0].message.content
```

### 2. Text Completion (Legacy)

```powershell
$body = @{
    model = "meta-llama/Llama-3.1-8B-Instruct"
    prompt = "Schreibe eine kurze Geschichte über KI:"
    max_tokens = 150
    temperature = 0.8
} | ConvertTo-Json

$response = Invoke-RestMethod -Uri "$baseUrl/v1/completions" `
                              -Method POST `
                              -ContentType "application/json" `
                              -Body $body

Write-Host $response.choices[0].text
```

### 3. Multi-Turn Conversation

```powershell
$conversation = @(
    @{role = "system"; content = "Du bist ein Code-Assistent."}
    @{role = "user"; content = "Schreibe eine Python-Funktion für Fibonacci."}
)

$body = @{
    model = "meta-llama/Llama-3.1-8B-Instruct"
    messages = $conversation
    max_tokens = 300
} | ConvertTo-Json -Depth 10

$response = Invoke-RestMethod -Uri "$baseUrl/v1/chat/completions" `
                              -Method POST `
                              -ContentType "application/json" `
                              -Body $body

# Antwort zur Konversation hinzufügen
$conversation += @{role = "assistant"; content = $response.choices[0].message.content}
$conversation += @{role = "user"; content = "Füge Dokumentation hinzu."}

# Nächste Anfrage...
```

---

## 🐍 Python Beispiele

### Mit OpenAI SDK (Empfohlen)

```python
from openai import OpenAI

# vLLM als OpenAI-kompatibler Server
client = OpenAI(
    base_url="http://<VLLM_SERVICE_IP>:8000/v1",
    api_key="dummy"  # vLLM benötigt keinen API Key
)

# Chat Completion
response = client.chat.completions.create(
    model="meta-llama/Llama-3.1-8B-Instruct",
    messages=[
        {"role": "system", "content": "Du bist ein hilfreicher Assistent."},
        {"role": "user", "content": "Was ist maschinelles Lernen?"}
    ],
    max_tokens=200,
    temperature=0.7
)

print(response.choices[0].message.content)
```

### Mit Requests

```python
import requests
import json

url = "http://<VLLM_SERVICE_IP>:8000/v1/chat/completions"

payload = {
    "model": "meta-llama/Llama-3.1-8B-Instruct",
    "messages": [
        {"role": "user", "content": "Hallo, wie geht es dir?"}
    ],
    "max_tokens": 100
}

response = requests.post(url, json=payload)
result = response.json()

print(result["choices"][0]["message"]["content"])
```

### Streaming Response

```python
from openai import OpenAI

client = OpenAI(
    base_url="http://<VLLM_SERVICE_IP>:8000/v1",
    api_key="dummy"
)

stream = client.chat.completions.create(
    model="meta-llama/Llama-3.1-8B-Instruct",
    messages=[{"role": "user", "content": "Erzähle eine Geschichte"}],
    stream=True,
    max_tokens=300
)

for chunk in stream:
    if chunk.choices[0].delta.content:
        print(chunk.choices[0].delta.content, end="", flush=True)
```

---

## 🌐 JavaScript/Node.js Beispiele

### Mit Fetch API

```javascript
const baseUrl = "http://<VLLM_SERVICE_IP>:8000";

async function chatCompletion(message) {
    const response = await fetch(`${baseUrl}/v1/chat/completions`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({
            model: "meta-llama/Llama-3.1-8B-Instruct",
            messages: [
                { role: "user", content: message }
            ],
            max_tokens: 150
        })
    });
    
    const data = await response.json();
    return data.choices[0].message.content;
}

// Verwendung
chatCompletion("Was ist Kubernetes?")
    .then(answer => console.log(answer));
```

### Mit OpenAI SDK

```javascript
import OpenAI from 'openai';

const client = new OpenAI({
    baseURL: 'http://<VLLM_SERVICE_IP>:8000/v1',
    apiKey: 'dummy'
});

async function main() {
    const completion = await client.chat.completions.create({
        model: "meta-llama/Llama-3.1-8B-Instruct",
        messages: [
            { role: "user", content: "Erkläre Docker in 3 Sätzen." }
        ],
        max_tokens: 100
    });
    
    console.log(completion.choices[0].message.content);
}

main();
```

---

## 🦀 Rust Beispiel

```rust
use reqwest;
use serde_json::json;

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let client = reqwest::Client::new();
    
    let payload = json!({
        "model": "meta-llama/Llama-3.1-8B-Instruct",
        "messages": [
            {"role": "user", "content": "Was ist Rust?"}
        ],
        "max_tokens": 150
    });
    
    let response = client
        .post("http://<VLLM_SERVICE_IP>:8000/v1/chat/completions")
        .json(&payload)
        .send()
        .await?
        .json::<serde_json::Value>()
        .await?;
    
    println!("{}", response["choices"][0]["message"]["content"]);
    
    Ok(())
}
```

---

## 📊 Advanced Features

### 1. Temperature & Top-P Control

```python
# Kreativ (hohe Temperature)
response = client.chat.completions.create(
    model="meta-llama/Llama-3.1-8B-Instruct",
    messages=[{"role": "user", "content": "Schreibe ein Gedicht"}],
    temperature=0.9,  # 0.0 - 2.0 (höher = kreativer)
    top_p=0.95
)

# Deterministisch (niedrige Temperature)
response = client.chat.completions.create(
    model="meta-llama/Llama-3.1-8B-Instruct",
    messages=[{"role": "user", "content": "Was ist 2+2?"}],
    temperature=0.1  # konsistentere Antworten
)
```

### 2. Logit Bias (Token-Steuerung)

```python
# Bestimmte Wörter bevorzugen/vermeiden
response = client.chat.completions.create(
    model="meta-llama/Llama-3.1-8B-Instruct",
    messages=[{"role": "user", "content": "Nenne Programmiersprachen"}],
    logit_bias={
        # Token-IDs für "Python" bevorzugen
        # Negative Werte = weniger wahrscheinlich
    }
)
```

### 3. Stop Sequences

```python
response = client.chat.completions.create(
    model="meta-llama/Llama-3.1-8B-Instruct",
    messages=[{"role": "user", "content": "Liste Farben:"}],
    stop=["\n\n", "###"]  # Stopp bei diesen Sequenzen
)
```

### 4. Presence & Frequency Penalty

```python
response = client.chat.completions.create(
    model="meta-llama/Llama-3.1-8B-Instruct",
    messages=[{"role": "user", "content": "Erkläre KI"}],
    presence_penalty=0.6,   # -2.0 bis 2.0 (neue Topics fördern)
    frequency_penalty=0.3   # -2.0 bis 2.0 (Wiederholungen reduzieren)
)
```

---

## 🔒 Best Practices

### 1. Error Handling

```python
from openai import OpenAI, APIError, Timeout

client = OpenAI(base_url="http://<VLLM_SERVICE_IP>:8000/v1", api_key="dummy")

try:
    response = client.chat.completions.create(
        model="meta-llama/Llama-3.1-8B-Instruct",
        messages=[{"role": "user", "content": "Test"}],
        timeout=30  # Timeout in Sekunden
    )
except Timeout:
    print("Request timed out")
except APIError as e:
    print(f"API Error: {e}")
```

### 2. Rate Limiting

```python
import time
from ratelimit import limits, sleep_and_retry

@sleep_and_retry
@limits(calls=10, period=60)  # Max 10 Anfragen pro Minute
def call_vllm(message):
    return client.chat.completions.create(
        model="meta-llama/Llama-3.1-8B-Instruct",
        messages=[{"role": "user", "content": message}]
    )
```

### 3. Retry Logic

```python
from tenacity import retry, stop_after_attempt, wait_exponential

@retry(
    stop=stop_after_attempt(3),
    wait=wait_exponential(multiplier=1, min=2, max=10)
)
def robust_call(message):
    return client.chat.completions.create(
        model="meta-llama/Llama-3.1-8B-Instruct",
        messages=[{"role": "user", "content": message}]
    )
```

---

## 🧪 Testing Tools

### cURL
```bash
curl -X POST "http://<VLLM_SERVICE_IP>:8000/v1/chat/completions" \
     -H "Content-Type: application/json" \
     -d '{
       "model": "meta-llama/Llama-3.1-8B-Instruct",
       "messages": [{"role": "user", "content": "Hallo!"}],
       "max_tokens": 50
     }'
```

### HTTPie
```bash
http POST http://<VLLM_SERVICE_IP>:8000/v1/chat/completions \
     model="meta-llama/Llama-3.1-8B-Instruct" \
     messages:='[{"role":"user","content":"Test"}]' \
     max_tokens:=50
```

---

## 📚 Weitere Ressourcen

- [OpenAI API Reference](https://platform.openai.com/docs/api-reference)
- [vLLM Documentation](https://docs.vllm.ai/)
- [Model Parameters Guide](https://docs.vllm.ai/en/latest/getting_started/quickstart.html)
