import json
import boto3
import os
import random
import string

dynamodb = boto3.resource('dynamodb')
table    = dynamodb.Table(os.environ['TABLE_NAME'])

HTML = """<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>URL Shortener</title>
  <style>
    body { font-family: system-ui; max-width: 500px; margin: 60px auto; padding: 0 20px; }
    input { width: 100%; padding: 10px; font-size: 16px; box-sizing: border-box; }
    button { margin-top: 10px; padding: 10px 20px; font-size: 16px; cursor: pointer; }
    #result { margin-top: 20px; padding: 12px; background: #f0f0f0; border-radius: 6px; display: none; }
  </style>
</head>
<body>
  <h1>URL Shortener</h1>
  <input id="url-input" type="url" placeholder="https://example.com/very/long/url">
  <button onclick="shorten()">Shorten</button>
  <div id="result"></div>
  <script>
    async function shorten() {
      const url = document.getElementById('url-input').value;
      const res = await fetch('/shorten', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ url })
      });
      const data = await res.json();
      const short = window.location.origin + '/' + data.short_code;
      const el = document.getElementById('result');
      el.style.display = 'block';
      el.innerHTML = 'Short link: <a href="' + short + '">' + short + '</a>';
    }
  </script>
</body>
</html>"""

def generate_code(length=6):
    return ''.join(random.choices(string.ascii_letters + string.digits, k=length))

def lambda_handler(event, context):
    method = event.get('requestContext', {}).get('http', {}).get('method', 'GET')
    path   = event.get('rawPath', '/')

    # Serve homepage
    if method == 'GET' and path == '/':
        return {
            'statusCode': 200,
            'headers': {'Content-Type': 'text/html'},
            'body': HTML
        }

    # Shorten a URL
    if method == 'POST' and path == '/shorten':
        body     = json.loads(event.get('body', '{}'))
        long_url = body.get('url')
        if not long_url:
            return resp(400, {'error': 'Missing url'})
        code = generate_code()
        table.put_item(Item={'short_code': code, 'original_url': long_url})
        return resp(200, {'short_code': code})

    # Redirect short code
    if method == 'GET' and path != '/':
        code   = path.lstrip('/')
        result = table.get_item(Key={'short_code': code})
        item   = result.get('Item')
        if not item:
            return resp(404, {'error': 'Not found'})
        return {
            'statusCode': 301,
            'headers': {'Location': item['original_url']},
            'body': ''
        }

    return resp(404, {'error': 'Route not found'})

def resp(status, body):
    return {
        'statusCode': status,
        'headers': {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*'
        },
        'body': json.dumps(body)
    }
