#!/bin/bash
grep "T t\|T ERR\|T match\|phase\|T !" "$1" | cut -c20- | awk '!s[$0]++' | cut -c1-${2:-150}
grep "desyncs" "$1" | tail -1 | grep -o "[0-9]* desyncs.*" 
