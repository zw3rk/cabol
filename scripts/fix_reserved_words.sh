#!/bin/bash
# Fix common reserved word issues in CABOL files

echo "Fixing reserved word issues in CABOL files..."

# Function to fix VALIDATE paragraph names
fix_validate_paragraphs() {
    local file=$1
    
    # Check if file has VALIDATE as a paragraph name (at start of line)
    if grep -q "^VALIDATE\.$" "$file"; then
        echo "Fixing VALIDATE paragraph in $file"
        # Replace VALIDATE. with VALIDATE-CONTRACT.
        sed -i.bak 's/^VALIDATE\.$/VALIDATE-CONTRACT./' "$file"
        
        # Also need to update any PERFORM VALIDATE statements
        sed -i.bak 's/PERFORM VALIDATE/PERFORM VALIDATE-CONTRACT/g' "$file"
        
        # Clean up backup files
        rm -f "${file}.bak"
    fi
}

# Process all .cabol files
find . -name "*.cabol" -type f | while read -r file; do
    fix_validate_paragraphs "$file"
done

echo "Done fixing reserved word issues."