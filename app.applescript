on run
	set picked to choose file with prompt "Chọn ảnh hoặc file PDF (giữ ⌘ để chọn nhiều):" with multiple selections allowed
	xuLy(picked)
end run

on open dropped
	xuLy(dropped)
end open

on xuLy(items_)
	set fmtList to {"JPEG (.jpg)", "PNG (.png)", "HEIC (.heic)", "AVIF (.avif)", "TIFF (.tiff)", "GIF (.gif)", "BMP (.bmp)", "PSD (.psd)", "Giữ nguyên đuôi"}
	set fmtChoice to choose from list fmtList with title "Nén Ảnh" with prompt "Định dạng (giữ ⌘ để chọn nhiều):" default items {"JPEG (.jpg)"} with multiple selections allowed
	if fmtChoice is false then return
	set fmts to ""
	repeat with c in fmtChoice
		set c to c as text
		if c starts with "Giữ" then
			set k to "giu"
		else if c starts with "JPEG" then
			set k to "jpeg"
		else
			set k to do shell script "echo " & quoted form of (word 1 of c) & " | tr 'A-Z' 'a-z'"
		end if
		if fmts is "" then
			set fmts to k
		else
			set fmts to fmts & "," & k
		end if
	end repeat
	set sizeChoice to choose from list {"Nhỏ (640px)", "Trung bình (1280px)", "Lớn (1920px)", "Kích cỡ thực"} with title "Nén Ảnh" with prompt "Kích cỡ hình ảnh:" default items {"Nhỏ (640px)"}
	if sizeChoice is false then return
	set sizeChoice to item 1 of sizeChoice
	if sizeChoice starts with "Nhỏ" then
		set maxd to "640"
	else if sizeChoice starts with "Trung" then
		set maxd to "1280"
	else if sizeChoice starts with "Lớn" then
		set maxd to "1920"
	else
		set maxd to "0"
	end if
	set scriptPath to POSIX path of (path to resource "nen.sh")
	set cmd to quoted form of scriptPath & " " & fmts & " " & maxd
	repeat with i in items_
		set cmd to cmd & " " & quoted form of POSIX path of i
	end repeat
	set result_ to do shell script cmd
	display dialog result_ & return & return & "Ảnh mới nằm trong thư mục \"Đã nén\" cạnh file gốc (PDF thì có thư mục con theo tên file)." with title "Xong" buttons {"OK"} default button 1
end xuLy
