# Railway 3-Way Stream Relay

OBS sends **one** RTMP stream to Railway. MediaMTX receives it, and FFmpeg forwards the already-encoded stream independently to YouTube, Twitch and Kick.

**No video/audio re-encoding is performed.** The relay uses `-c copy`.

## Architecture

OBS -> Railway TCP Proxy -> MediaMTX -> 3 independent FFmpeg relays

## Deploy on Railway

1. Create a new Railway project.
2. Deploy this folder/repository.
3. Open the service **Settings -> Networking -> TCP Proxy**.
4. Create a TCP Proxy for internal port **1935**.
5. Railway will give you a public hostname and port such as `something.proxy.rlwy.net:15140`.

Railway documents TCP Proxy as the way to expose non-HTTP TCP services. See: https://docs.railway.com/networking/tcp-proxy

## Variables

Set these Railway variables. Do not commit them to GitHub.

`STREAM_KEY`

A random secret used as the OBS publish key. Example: `my-long-random-stream-key-93x7`

`YOUTUBE_URL`

The complete YouTube ingest/publish URL, including the stream key. Example shape:
`rtmps://YOUR_YOUTUBE_INGEST_HOST/app/YOUR_YOUTUBE_KEY`

`TWITCH_URL`

The complete Twitch ingest/publish URL, including the stream key. Example shape:
`rtmps://YOUR_TWITCH_INGEST_HOST/app/YOUR_TWITCH_KEY`

`KICK_URL`

The complete Kick ingest/publish URL, including the stream key. Use the exact ingest URL supplied by Kick.

You can leave a destination variable empty if you don't want to relay to that platform.

## OBS configuration

In OBS choose **Settings -> Stream -> Custom**.

Server:

`rtmp://YOUR_TCP_PROXY_DOMAIN:YOUR_TCP_PROXY_PORT/live`

Stream Key:

`YOUR_STREAM_KEY`

The `YOUR_STREAM_KEY` must exactly match Railway's `STREAM_KEY` variable.

Example:

Server: `rtmp://something.proxy.rlwy.net:15140/live`

Stream Key: `my-long-random-stream-key-93x7`

The resulting RTMP path is `live/my-long-random-stream-key-93x7`.

## Recommended OBS test settings

Start with:

- H.264 video
- AAC audio
- 1920x1080
- 30 or 60 FPS
- 5000 Kbps video bitrate
- Keyframe interval: 2 seconds

Once the relay works, you can test 6000 Kbps.

## What happens during a stream

When OBS publishes, MediaMTX makes the path available and starts `relay.sh`.

`relay.sh` starts three separate FFmpeg processes:

- YouTube
- Twitch
- Kick

Each process reads the same local RTSP stream and uses `-c copy`, so there is no re-encoding.

If one destination disconnects, that FFmpeg process retries every 3 seconds. The other destinations continue independently.

When OBS stops, MediaMTX terminates the hook and the relay processes are cleaned up.

## Security

The relay is not a public multi-user service. The `STREAM_KEY` is effectively the password for publishing.

Use a long random value and never publish it in GitHub, screenshots, logs or chat.

If you accidentally expose a destination stream key, rotate that key at the corresponding platform.

## Railway cost note

Railway currently charges for CPU, memory and network egress. The Hobby plan is $5/month and that subscription is applied toward resource usage; network egress is currently listed at $0.05/GB. A free trial grants $5 once and expires after 30 days.

At 5000 Kbps video, three destinations generate roughly 15 Mbps of outbound media. For about 17 hours/month, that is roughly 115 GB of outbound media before protocol overhead. At 6000 Kbps, it is roughly 138 GB.

Watch Railway's Usage page after the first test. Do not assume the $5 credit corresponds to a fixed number of GB because CPU/RAM usage is also billed.

## Important Railway networking note

Do not use a normal Railway HTTP domain for OBS RTMP. Use the **TCP Proxy hostname and TCP Proxy port** generated for internal port 1935.

Railway also exposes `RAILWAY_TCP_PROXY_DOMAIN` and `RAILWAY_TCP_PROXY_PORT` as reference variables.

## Local test

Build:

`docker build -t railway-stream-relay .`

Run:

`docker run --rm -p 1935:1935 -p 8554:8554 -e STREAM_KEY='test123' -e YOUTUBE_URL='...' -e TWITCH_URL='...' -e KICK_URL='...' railway-stream-relay`

Then configure OBS:

Server: `rtmp://127.0.0.1:1935/live`

Stream Key: `test123`

## Troubleshooting

### OBS cannot connect

Check that Railway TCP Proxy is enabled for internal port 1935 and that OBS uses the proxy hostname and proxy port.

### OBS connects but a destination is offline

Open Railway deployment logs and look for:

`[relay] starting YouTube`

`[relay] starting Twitch`

`[relay] starting Kick`

Also verify that the corresponding `*_URL` variable is the complete ingest URL including its platform stream key.

### One site fails

This design intentionally uses independent FFmpeg processes. A failure at one destination should not require re-encoding or stop the other destinations.

### Stream has audio/video compatibility problems

The relay cannot fix codec incompatibilities because it deliberately does not re-encode. Use H.264 + AAC from OBS and platform-compatible settings.
