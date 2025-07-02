#!/usr/bin/env python3
"""
Visualize sourcemap mappings to help with manual adjustment.
Usage: python3 visualize_sourcemap.py <sourcemap.json>
"""

import json
import sys
from typing import List, Tuple

def decode_vlq(encoded: str) -> List[int]:
    """Decode a Base64 VLQ encoded string into integers."""
    BASE64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    VLQ_BASE_SHIFT = 5
    VLQ_BASE = 1 << VLQ_BASE_SHIFT
    VLQ_BASE_MASK = VLQ_BASE - 1
    VLQ_CONTINUATION_BIT = VLQ_BASE
    
    values = []
    i = 0
    
    while i < len(encoded):
        result = 0
        shift = 0
        continuation = True
        
        while continuation and i < len(encoded):
            digit = BASE64_CHARS.index(encoded[i])
            i += 1
            
            continuation = (digit & VLQ_CONTINUATION_BIT) != 0
            digit &= VLQ_BASE_MASK
            result += digit << shift
            shift += VLQ_BASE_SHIFT
        
        # Convert from VLQ signed format
        if result & 1:
            result = -((result >> 1))
        else:
            result = result >> 1
            
        values.append(result)
    
    return values

def parse_mappings(mappings: str) -> List[List[Tuple[int, ...]]]:
    """Parse the mappings string into structured data."""
    lines = mappings.split(';')
    parsed_lines = []
    
    for line in lines:
        if not line:
            parsed_lines.append([])
            continue
            
        segments = line.split(',')
        parsed_segments = []
        
        for segment in segments:
            if segment:
                values = decode_vlq(segment)
                parsed_segments.append(tuple(values))
        
        parsed_lines.append(parsed_segments)
    
    return parsed_lines

def main():
    if len(sys.argv) != 2:
        print("Usage: python3 visualize_sourcemap.py <sourcemap.json>")
        sys.exit(1)
    
    with open(sys.argv[1], 'r') as f:
        sourcemap = json.load(f)
    
    print(f"Sourcemap for: {sourcemap['file']}")
    print(f"Source file: {sourcemap['sources'][0] if sourcemap['sources'] else 'None'}")
    print(f"Names: {', '.join(sourcemap.get('names', []))}")
    print("\nMappings breakdown:")
    print("-" * 80)
    
    parsed = parse_mappings(sourcemap['mappings'])
    
    # Track absolute positions
    gen_line = 0
    gen_col = 0
    source_idx = 0
    source_line = 0
    source_col = 0
    name_idx = 0
    
    for line_idx, line_segments in enumerate(parsed):
        if line_segments:
            print(f"\nGenerated line {gen_line + 1}:")
            gen_col = 0  # Reset column for new line
            
            for segment in line_segments:
                if len(segment) >= 1:
                    gen_col += segment[0]
                if len(segment) >= 2:
                    source_idx += segment[1]
                if len(segment) >= 3:
                    source_line += segment[2]
                if len(segment) >= 4:
                    source_col += segment[3]
                if len(segment) >= 5:
                    name_idx += segment[4]
                    name = sourcemap['names'][name_idx] if name_idx < len(sourcemap.get('names', [])) else '?'
                    print(f"  Col {gen_col}: Source L{source_line + 1}:C{source_col + 1} (name: {name})")
                else:
                    print(f"  Col {gen_col}: Source L{source_line + 1}:C{source_col + 1}")
        
        gen_line += 1

if __name__ == "__main__":
    main()