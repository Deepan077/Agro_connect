#!/bin/bash

echo "================================================================"
echo "   FIXING AGRO CONNECT DATABASE - AUTOMATED HELPER"
echo "================================================================"
echo ""
echo "⚠️  CRITICAL: This error CANNOT be fixed by code alone!"
echo "    You MUST create the products table in Supabase Dashboard"
echo ""
echo "Press Enter to start the fix process..."
read

# Try to open Supabase dashboard
echo ""
echo "Step 1: Opening Supabase Dashboard..."
if command -v xdg-open > /dev/null; then
    xdg-open "https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw" &
elif command -v open > /dev/null; then
    open "https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw" &
else
    echo "Please manually open: https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw"
fi

echo ""
echo "Have you logged into Supabase Dashboard? (y/n)"
read answer

if [ "$answer" = "y" ]; then
    echo ""
    echo "Step 2: Opening SQL Editor..."
    if command -v xdg-open > /dev/null; then
        xdg-open "https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw/sql/new" &
    elif command -v open > /dev/null; then
        open "https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw/sql/new" &
    fi
    
    echo ""
    echo "Step 3: Copying SQL to clipboard..."
    
    if command -v xclip > /dev/null; then
        cat database/SIMPLE_FIX_products.sql | xclip -selection clipboard
        echo "✅ SQL copied to clipboard! Paste it in the SQL Editor and click RUN"
    elif command -v pbcopy > /dev/null; then
        cat database/SIMPLE_FIX_products.sql | pbcopy
        echo "✅ SQL copied to clipboard! Paste it in the SQL Editor and click RUN"
    else
        echo "⚠️  Opening SQL file for you to copy manually..."
        cat database/SIMPLE_FIX_products.sql
    fi
    
    echo ""
    echo "After running the SQL, press Enter to verify..."
    read
    
    echo ""
    echo "Step 4: Opening Table Editor to verify..."
    if command -v xdg-open > /dev/null; then
        xdg-open "https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw/editor" &
    elif command -v open > /dev/null; then
        open "https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw/editor" &
    fi
    
    echo ""
    echo "================================================================"
    echo "  Do you see 'products' in the table list? (y/n)"
    echo "================================================================"
    read verify
    
    if [ "$verify" = "y" ]; then
        echo ""
        echo "✅ SUCCESS! The products table has been created!"
        echo "   Now restart your app and the error should be gone."
    else
        echo ""
        echo "❌ Table not found. The SQL may have failed."
        echo "   Check for error messages in the SQL Editor."
    fi
else
    echo ""
    echo "Please login to Supabase first:"
    echo "https://supabase.com/dashboard"
fi

echo ""
echo "Press Enter to exit..."
read
