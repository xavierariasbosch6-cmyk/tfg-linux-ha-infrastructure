#!/bin/sh
exec curl --noproxy '*' -fsS --max-time 1 -o /dev/null http://127.0.0.1:8080/lb-health
