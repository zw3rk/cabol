#!/bin/bash
# Add standard LINKAGE SECTION to CABOL files that are missing it

echo "Adding LINKAGE SECTION to files that need it..."

# Function to check if file has LINKAGE SECTION
has_linkage_section() {
    grep -q "LINKAGE SECTION" "$1"
}

# Function to add LINKAGE SECTION after WORKING-STORAGE SECTION
add_linkage_section() {
    local file=$1
    
    # Check if file already has LINKAGE SECTION
    if has_linkage_section "$file"; then
        return 0
    fi
    
    # Check if file has WORKING-STORAGE SECTION
    if ! grep -q "WORKING-STORAGE SECTION" "$file"; then
        echo "Warning: $file doesn't have WORKING-STORAGE SECTION, skipping..."
        return 1
    fi
    
    echo "Adding LINKAGE SECTION to $file"
    
    # Create a temporary file
    tmp_file="${file}.tmp"
    
    # Process the file
    awk '
    /^PROCEDURE DIVISION/ {
        if (!linkage_added) {
            print ""
            print "LINKAGE SECTION."
            print "01 DATUM."
            print "   05 FIELD1 PIC X(1)."
            print "01 REDEEMER."
            print "   05 FIELD1 PIC X(1)."
            print "01 SCRIPT-CONTEXT."
            print "   05 FIELD1 PIC X(1)."
            linkage_added = 1
        }
    }
    { print }
    ' "$file" > "$tmp_file"
    
    # Replace original file
    mv "$tmp_file" "$file"
}

# Process specific directories known to have this issue
for dir in test/sourcemaps; do
    if [ -d "$dir" ]; then
        find "$dir" -name "*.cabol" -type f | while read -r file; do
            add_linkage_section "$file"
        done
    fi
done

echo "Done adding LINKAGE sections."