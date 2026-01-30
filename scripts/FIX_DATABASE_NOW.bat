@echo off
echo ================================================================
echo    FIXING AGRO CONNECT DATABASE - STEP BY STEP HELPER
echo ================================================================
echo.
echo This error CANNOT be fixed by code. You MUST use Supabase Dashboard.
echo.
echo Press any key to open Supabase Dashboard in your browser...
pause > nul

start https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw

echo.
echo ================================================================
echo  STEP 1: Login to Supabase (browser should now be open)
echo ================================================================
echo.
echo Press any key when you're logged in and can see your project...
pause > nul

echo.
echo ================================================================
echo  STEP 2: Open SQL Editor
echo ================================================================
echo.
echo In the LEFT sidebar, click "SQL Editor"
echo Then click the "+ New Query" button
echo.
echo Press any key when SQL Editor is open...
pause > nul

start https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw/sql/new

echo.
echo ================================================================
echo  STEP 3: Copy the SQL
echo ================================================================
echo.
echo Opening the SQL file in Notepad for you to copy...
echo.
pause

start notepad "%~dp0database\SIMPLE_FIX_products.sql"

echo.
echo ================================================================
echo  STEP 4: PASTE AND RUN
echo ================================================================
echo.
echo 1. Copy ALL the text from the Notepad window
echo 2. Go back to your browser (Supabase SQL Editor)
echo 3. Paste the SQL into the editor
echo 4. Click the RUN button (or press Ctrl+Enter)
echo 5. Wait for "Success" message
echo.
echo Press any key when you've run the SQL successfully...
pause > nul

echo.
echo ================================================================
echo  STEP 5: Verify Table Created
echo ================================================================
echo.
echo Opening Table Editor to verify...
echo.
pause

start https://supabase.com/dashboard/project/nptnisllrrylrfoboyuw/editor

echo.
echo Look for "products" in the list of tables on the left.
echo If you see it, SUCCESS! Close this window and restart your app.
echo.
echo If you DON'T see it, the SQL didn't run correctly.
echo Share the error message you got for help.
echo.
pause
