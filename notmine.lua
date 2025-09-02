local Image = {}
Image.__index = Image

-------IMGMod-------

local function cloneTable(t)
	local res = {}
	local count = #t
	for i = 1, count do
		res[i] = t[i]
	end
	return res
end

function Image.new(width, height)
	assert(typeof(width) == "number" and math.floor(width) == width and width > 0, "Invalid width provided")
	assert(typeof(height) == "number" and math.floor(height) == height and height > 0, "Invalid height provided")

	local img = {}
	img.width = width
	img.height = height
	img.pixelByteSize = 3
	img.pixels = {}

	for y = 1, height do
		for x = 1, width do
			table.insert(img.pixels, {255, 255, 255})
		end
	end

	setmetatable(img, Image)
	return img
end

function Image.fromPNG(width, height, pixelData)
	assert(typeof(width) == "number" and math.floor(width) == width and width > 0, "Invalid width provided")
	assert(typeof(height) == "number" and math.floor(height) == height and height > 0, "Invalid height provided")
	print(#pixelData)
	print(width * height)
	print(typeof(pixelData[1]))
	print(typeof(pixelData))
	assert(typeof(pixelData) == "table" and typeof(pixelData[1]) == "number" and #pixelData == width * height, "Invalid pixelData provided")

	local img = {}
	img.width = width
	img.height = height
	img.pixelByteSize = 3
	img.pixels = {}

	for i = 1, #pixelData, 4 do
		table.insert(img.pixels, {pixelData[i], pixelData[i + 1], pixelData[i + 2], pixelData[i + 3]})
	end

	setmetatable(img, Image)
	return img
end

function Image.fromJPEG(width, height, pixelData)
	assert(typeof(width) == "number" and math.floor(width) == width and width > 0, "Invalid width provided")
	assert(typeof(height) == "number" and math.floor(height) == height and height > 0, "Invalid height provided")
	assert(typeof(pixelData) == "table" and typeof(pixelData[1]) == "number" and #pixelData / 3 == width * height, "Invalid pixelData provided")

	local img = {}
	img.width = width
	img.height = height
	img.pixelByteSize = 3
	img.pixels = {}

	for i = 1, #pixelData, 3 do
		table.insert(img.pixels, {pixelData[i], pixelData[i + 1], pixelData[i + 2]})
	end

	setmetatable(img, Image)	
	return img
end

function Image.fromMonochrome(width, height, pixelData)
	assert(typeof(width) == "number" and math.floor(width) == width and width > 0, "Invalid width provided")
	assert(typeof(height) == "number" and math.floor(height) == height and height > 0, "Invalid height provided")
	print(#pixelData)
	print(width, height, width * height)
	assert(typeof(pixelData) == "table" and typeof(pixelData[1]) == "number" and #pixelData == width * height, "Invalid pixelData provided")

	local img = {}
	img.width = width
	img.height = height
	img.pixelByteSize = 1
	img.pixels = {}

	for i = 1, #pixelData do
		table.insert(img.pixels, pixelData[i])
	end

	setmetatable(img, Image)	
	return img
end

function Image.fromPixelArray(width, height, pixelArray)
	assert(typeof(pixelArray) == "table" and typeof(pixelArray[1]) == "table", "Invalid pixelArray provided")
	assert(typeof(width) == "number" and math.floor(width) == width and width > 0, "Invalid width provided")
	assert(typeof(height) == "number" and math.floor(height) == height and height > 0, "Invalid height provided")
	local pixelByteSize = #pixelArray[1]
	if pixelByteSize ~= 1 and pixelByteSize ~= 3 and pixelByteSize ~= 4 then
		error("Pixels are of invalid size")
	end
	if width * height ~= #pixelArray then
		error("Pixel array does not match image width and height")
	end

	local img = {}
	img.width = width
	img.height = height
	img.pixelByteSize = pixelByteSize
	img.pixels = {}

	if pixelByteSize > 1 then
		for i = 1, #pixelArray do
			table.insert(img.pixels, pixelArray[i])
		end
	else
		for i = 1, #pixelArray do
			table.insert(img.pixels, pixelArray[i][1])
		end
	end

	setmetatable(img, Image)
	return img
end

function Image.copy(img)
	assert(typeof(img) == "table" and typeof(img.pixels) == "table" and typeof(img.width) == "number" and typeof(img.height) == "number" and typeof(img.pixelByteSize) == "number", "Invalid image provided")
	if img.pixelByteSize == 4 or img.pixelByteSize == 3 then
		return Image.fromPixelArray(img.width, img.height, img.pixels)
	elseif img.pixelByteSize == 1 then
		return Image.fromMonochrome(img.width, img.height, img.pixels)
	end
	error("Could not copy image, invalid image provided")
end

function Image:applyKernel(kernel)
	assert(typeof(kernel) == "table" and typeof(kernel[1]) == "table" and typeof(kernel[1][1]) == "number", "Expected 2D table, got 1D table")
	local n1 = math.floor(0.5 * (#kernel - 1))
	local n2 = math.floor(0.5 * (#kernel[1] - 1))
	local tmpHeight = self.height - n1
	local tmpWidth = self.width - n2
	local start1 = 1 + n1
	local start2 = 1 + n2
	local newPixels = cloneTable(self.pixels)
	if self.pixelByteSize == 1 then
		for i = start1, tmpHeight do
			for j = start2, tmpWidth do
				local index = (i - 1) * self.width + j
				local newPixel = 0
				for a = -n1, n1 do
					for b = -n2, n2 do
						local currentIndex = index + a * self.width + b
						newPixel = newPixel + self.pixels[currentIndex] * kernel[a + start1][b + start2]
					end
				end
				newPixels[index] = math.min(255, math.max(0, newPixel))
			end
		end
	elseif self.pixelByteSize == 3 then
		for i = start1, tmpHeight do
			for j = start2, tmpWidth do
				local index = (i - 1) * self.width + j
				local newPixel = table.create(self.pixelByteSize, 0)
				for a = -n1, n1 do
					for b = -n2, n2 do
						local currentIndex = index + a * self.width + b
						for k = 1, self.pixelByteSize do
							newPixel[k] = newPixel[k] + self.pixels[currentIndex][k] * kernel[a + start1][b + start2]
						end
					end
				end
				newPixels[index] = {}
				for k = 1, self.pixelByteSize do
					newPixels[index][k] = math.min(255, math.max(0, newPixel[k]))
				end
			end
		end
	end
	self.pixels = newPixels
end

function Image:cannyEdges()
	self:gaussianBlur5x5()
	self:grayscale()
	local kernelX = {
		{-1, 0, 1},
		{-2, 0, 2},
		{-1, 0, 1}
	}
	local kernelY = {
		{1, 2, 1},
		{0, 0, 0},
		{-1, -2, -1}
	}
	local n = math.floor(0.5 * (#kernelX - 1))
	local tmpHeight = self.height - n
	local tmpWidth = self.width - n
	local start = n + 1
	local newPixels = cloneTable(self.pixels)
	if self.pixelByteSize == 1 then
		for i = start, tmpHeight do
			for j = start, tmpWidth do
				local index = (i - 1) * self.width + j
				local newPixelX = 0
				local newPixelY = 0
				for a = -n, n do
					for b = -n, n do
						local currentIndex = index + a * self.width + b
						newPixelX = newPixelX + self.pixels[currentIndex] * kernelX[a + start][b + start]
						newPixelY = newPixelY + self.pixels[currentIndex] * kernelY[a + start][b + start]
					end
				end
				local magnitude = math.sqrt(newPixelX * newPixelX + newPixelY * newPixelY)
				newPixels[index] = math.min(255, math.max(0, magnitude))
				--local theta = math.atan2(newPixelY, newPixelX)
			end
		end	
	elseif self.pixelByteSize == 3 or self.pixelByteSize == 4 then
		for i = start, tmpHeight do
			for j = start, tmpWidth do
				local index = (i - 1) * self.width + j
				local newPixelX = table.create(self.pixelByteSize, 0)
				local newPixelY = table.create(self.pixelByteSize, 0)
				for a = -n, n do
					for b = -n, n do
						local currentIndex = index + a * self.width + b
						for k = 1, self.pixelByteSize do
							newPixelX[k] = newPixelX[k] + self.pixels[currentIndex][k] * kernelX[a + start][b + start]
							newPixelY[k] = newPixelY[k] + self.pixels[currentIndex][k] * kernelY[a + start][b + start]
						end
					end
				end
				newPixels[index] = {}
				for k = 1, self.pixelByteSize do
					local magnitude = math.sqrt(newPixelX[k] * newPixelX[k] + newPixelY[k] * newPixelY[k])
					newPixels[index][k] = math.min(255, math.max(0, magnitude))
					--local theta = math.atan2(newPixelY[k], newPixelX[k])
				end
			end
		end
	end
	self.pixels = newPixels
end

function Image:edges()
	self:applyKernel({
		{-1, -1, -1},
		{-1, 8, -1},
		{-1, -1, -1}
	})
end

function Image:horizontalLines()
	self:applyKernel({
		{-1, -1, -1},
		{2, 2, 2},
		{-1, -1, -1}
	})
end

function Image:verticalLines()
	self:applyKernel({
		{-1, 2, -1},
		{-1, 2, -1},
		{-1, 2, -1}
	})
end

function Image:boxBlur(size)
	if typeof(size) ~= "number" or math.floor(size) ~= size then
		size = 3
		warn("Invalid size provided")
	end
	local blurSize = size
	local kernel = {}
	for i = 1, blurSize do
		kernel[i] = {}
		for j = 1, blurSize do
			kernel[i][j] = 1/9
		end
	end
	self:applyKernel(kernel)
end

function Image:gaussianBlur()
	self:applyKernel({
		{1/16, 1/8, 1/16},
		{1/8, 1/4, 1/8},
		{1/16, 1/8, 1/16}
	})
end

function Image:gaussianBlur5x5()
	self:applyKernel({
		{1 / 256, 4 / 256, 6 / 256, 4 / 256, 1 / 256},
		{4 / 256, 16 / 256, 24 / 256, 16 / 256, 4 / 256},
		{6 / 256, 24 / 256, 36 / 256, 24 / 256, 6 / 256},
		{4 / 256, 16 / 256, 24 / 256, 16 / 256, 4 / 256},
		{1 / 256, 4 / 256, 6 / 256, 4 / 256, 1 / 256},
	})
end

function Image:sharpen()
	self:applyKernel({
		{0, -1, 0},
		{-1, 5, -1},
		{0, -1, 0}
	})
end

function Image:unsharpen()
	self:applyKernel({
		{-1/256, -4/256, -6/256, -4/256, -1/256},
		{-4/256, -16/256, -24/256, -16/256, -4/256},
		{-6/256, -24/256, 476/256, -24/256, -6/256},
		{-4/256, -16/256, -24/256, -16/256, -4/256},
		{-1/256, -4/256, -6/256, -4/256, -1/256},
	})
end

function Image:grayscale()
	if self.pixelByteSize == 3 or self.pixelByteSize == 4 then
		local pixelCount = #self.pixels
		for i = 1, pixelCount do
			local pixel = self.pixels[i]
			self.pixels[i] = math.floor((pixel[1] + pixel[2] + pixel[3]) / 3)
		end
		self.pixelByteSize = 1
	elseif self.pixelByteSize == 1 then
		error("Image is already grayscaled")
	end
end

function Image:rotate90()
	local newPixels = {}
	for i = 1, self.width do
		for j = 1, self.height do
			table.insert(newPixels, self.pixels[(self.height - j) * self.width + i])
		end
	end
	local tmp = self.height
	self.height = self.width
	self.width = tmp
	self.pixels = newPixels
end

function Image:rotate180()
	local newPixels = {}
	for i = self.pixelCount, 1, -1 do
		table.insert(newPixels, self.pixels[i])
	end
	self.pixels = newPixels
end

function Image:flipX()
	local newPixels = {}
	for i = 1, self.width do
		for j = 1, self.height do
			table.insert(newPixels, self.pixels[(self.width - i) * self.width + j])
		end
	end
	self.pixels = newPixels
end

function Image:flipY()
	local newPixels = {}
	for i = 1, self.width do
		for j = 1, self.height do
			table.insert(newPixels, self.pixels[(i - 1) * self.width + (self.height - j + 1)])
		end
	end
	self.pixels = newPixels
end

function Image:invert()
	local newPixels = {}
	if self.pixelByteSize == 3 then
		for i = 1, self.pixelCount do
			local pixel = self.pixels[i]
			table.insert(newPixels, {255 - pixel[1], 255 - pixel[2], 255 - pixel[3]})
		end
	elseif self.pixelByteSize == 1 then
		for i = 1, self.pixelCount do
			table.insert(newPixels, 255 - self.pixels[i])
		end
	end
	self.pixels = newPixels
end

function Image:composite(composite_img, x, y, alpha)
	assert(typeof(composite_img) == "table" and typeof(composite_img.pixels) == "table" and typeof(composite_img.width) == "number" and typeof(composite_img.height) == "number" and typeof(composite_img.pixelByteSize) == "number" and composite_img.pixelByteSize == self.pixelByteSize, "Invalid image provided")
	if typeof(x) ~= "number" or math.floor(x) ~= x or x >= self.width or x <= -self.width then
		warn("x-offset exceeds image limits")
		x = 0
	end
	if typeof(y) ~= "number" or math.floor(y) ~= y or y >= self.height or y <= -self.height then
		warn("y-offset exceeds image limits.")
		y = 0		
	end
	if typeof(alpha) ~= "number" or alpha < 0 or alpha > 1 then
		warn("alpha exceeds limits")
		alpha = 0
	end
	local xOffset = x
	local yOffset = y
	local minY = math.max(1, yOffset + 1)
	local maxY = math.min(self.height, yOffset + composite_img.height)
	local minX = math.max(1, xOffset + 1)
	local maxX = math.min(self.width, xOffset + composite_img.width)

	if composite_img.pixelByteSize == 1 then
		for i = minY, maxY do
			for j = minX, maxX do
				local originalIndex = (i - 1) * self.width + j
				local compositeIndex = (i - 1 - yOffset) * composite_img.width - xOffset + j
				self.pixels[originalIndex] = math.floor(self.pixels[originalIndex] * (1 - alpha) + composite_img.pixels[compositeIndex] * alpha)
			end
		end
	elseif composite_img.pixelByteSize == 3 then
		for i = minY, maxY do
			for j = minX, maxX do
				local originalIndex = (i - 1) * self.width + j
				local compositeIndex = (i - 1 - yOffset) * composite_img.width - xOffset + j
				local newPixel = self.pixels[originalIndex]
				for k = 1, composite_img.pixelByteSize do
					newPixel[k] = math.floor(newPixel[k] * (1 - alpha) + composite_img.pixels[compositeIndex][k] * alpha)
				end
				self.pixels[originalIndex] = newPixel
			end
		end
	end
end

function Image:setPixel(x, y, pixel)
	assert(typeof(x) == "number" and x > 0 and math.floor(x) == x and x <= self.width, "Expected x to be a positive integer, received", x)
	assert(typeof(y) == "number" and y > 0 and math.floor(y) == y and y <= self.height, "Expected y to be a positive integer, received", y)
	assert((typeof(pixel) == "table" and self.pixelByteSize == #pixel) or (typeof(pixel) == "number" and self.pixelByteSize == 1), "Expected pixel to be a table or number with the same byteSize as the image pixels")
	local index = (y - 1) * self.width + x
	if self.pixelByteSize == 1 then
		self.pixels[index] = math.floor(pixel)
	elseif self.pixelByteSize == 3 or self.pixelByteSize == 4 then
		for i = 1, self.pixelByteSize do
			if typeof(pixel[i]) == "number" then
				self.pixels[index][i] = math.floor(pixel[i])
			end
		end
	end
end

function Image:getPixel(x, y)
	assert(typeof(x) == "number" and x > 0 and math.floor(x) == x and x <= self.width, "Expected x to be a positive integer, received", x)
	assert(typeof(y) == "number" and y > 0 and math.floor(y) == y and y <= self.height, "Expected y to be a positive integer, received", y)
	return self.pixels[(y - 1) * self.width + x]
end

-------chunks-------

local PNG = {}
PNG.__index = PNG

local chunks = {};
local function IDAT(file, chunk)
	local crc = chunk.CRC
	local hash = file.Hash or 0

	local data = chunk.Data
	local buffer = data.Buffer

	file.Hash = bit32.bxor(hash, crc)
	file.ZlibStream = file.ZlibStream .. buffer
end

chunks['IDAT'] = IDAT;

local function IEND(file)
	file.Reading = nil
end
chunks['IEND'] = IEND;

local function IHDR(file, chunk)
	local data = chunk.Data

	file.Width = data:ReadInt32();
	file.Height = data:ReadInt32();

	file.BitDepth = data:ReadByte();
	file.ColorType = data:ReadByte();

	file.Methods =
		{
			Compression = data:ReadByte();
			Filtering   = data:ReadByte();
			Interlace   = data:ReadByte();
		}
end


chunks['IHDR'] = IHDR;

local function PLTE(file, chunk)
	if not file.Palette then
		file.Palette = {}
	end

	local data = chunk.Data
	local palette = data:ReadAllBytes()

	if #palette % 3 ~= 0 then
		error("[ERROR]: Invalid PLTE chunk.")
	end

	for i = 1, #palette, 3 do
		local r = palette[i]
		local g = palette[i + 1]
		local b = palette[i + 2]

		local color = Color3.fromRGB(r, g, b)
		local index = #file.Palette + 1

		file.Palette[index] = color
	end
end


chunks['PLTE'] = PLTE;

local function bKGD(file, chunk)
	local data = chunk.Data

	local bitDepth = file.BitDepth
	local colorType = file.ColorType

	bitDepth = (2 ^ bitDepth) - 1

	if colorType == 3 then
		local index = data:ReadByte()
		file.BackgroundColor = file.Palette[index]
	elseif colorType == 0 or colorType == 4 then
		local gray = data:ReadUInt16() / bitDepth
		file.BackgroundColor = Color3.fromHSV(0, 0, gray)
	elseif colorType == 2 or colorType == 6 then
		local r = data:ReadUInt16() / bitDepth
		local g = data:ReadUInt16() / bitDepth
		local b = data:ReadUInt16() / bitDepth
		file.BackgroundColor = Color3.new(r, g, b)
	end
end

chunks['bKGD'] = bKGD;

local colors = {"White", "Red", "Green", "Blue"}

local function cHRM(file, chunk)
	local chrome = {}
	local data = chunk.Data

	for i = 1, 4 do
		local color = colors[i]

		chrome[color] =
			{
				[1] = data:ReadUInt32() / 10e4;
				[2] = data:ReadUInt32() / 10e4;
			}
	end

	file.Chromaticity = chrome
end

chunks['cHRM'] = cHRM;

local function gAMA(file, chunk)
	local data = chunk.Data
	local value = data:ReadUInt32()
	file.Gamma = value / 10e4
end

chunks['gAMA'] = gAMA;

local function sRGB(file, chunk)
	local data = chunk.Data
	file.RenderIntent = data:ReadByte()
end

chunks['sRGB'] = sRGB;

local function tEXt(file, chunk)
	local data = chunk.Data
	local key, value = "", ""

	for byte in data:IterateBytes() do
		local char = string.char(byte)

		if char == '\0' then
			key = value
			value = ""
		else
			value = value .. char
		end
	end

	file.Metadata[key] = value
end

chunks['tEXt'] = tEXt;

local function tIME(file, chunk)
	local data = chunk.Data

	local timeStamp = 
		{
			Year  = data:ReadUInt16();
			Month = data:ReadByte();
			Day   = data:ReadByte();

			Hour   = data:ReadByte();
			Minute = data:ReadByte();
			Second = data:ReadByte();
		}

	file.TimeStamp = timeStamp
end

chunks['tIME'] = tIME;

local function tRNS(file, chunk)
	local data = chunk.Data

	local bitDepth = file.BitDepth
	local colorType = file.ColorType

	bitDepth = (2 ^ bitDepth) - 1

	if colorType == 3 then
		local palette = file.Palette
		local alphaMap = {}

		for i = 1, #palette do
			local alpha = data:ReadByte()

			if not alpha then
				alpha = 255
			end

			alphaMap[i] = alpha
		end

		file.AlphaData = alphaMap
	elseif colorType == 0 then
		local grayAlpha = data:ReadUInt16()
		file.Alpha = grayAlpha / bitDepth
	elseif colorType == 2 then
		-- TODO: This seems incorrect...
		local r = data:ReadUInt16() / bitDepth
		local g = data:ReadUInt16() / bitDepth
		local b = data:ReadUInt16() / bitDepth
		file.Alpha = Color3.new(r, g, b)
	else
		error("[ERROR]: Invalid tRNS chunk.")
	end	
end


chunks['tRNS'] = tRNS;

local Deflate = {}

local band = bit32.band
local lshift = bit32.lshift
local rshift = bit32.rshift

local BTYPE_NO_COMPRESSION = 0
local BTYPE_FIXED_HUFFMAN = 1
local BTYPE_DYNAMIC_HUFFMAN = 2

local lens = -- Size base for length codes 257..285
	{
		[0] = 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31,
		35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258
	}

local lext = -- Extra bits for length codes 257..285
	{
		[0] = 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2,
		3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0
	}

local dists = -- Offset base for distance codes 0..29
	{
		[0] = 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193,
		257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145,
		8193, 12289, 16385, 24577
	}

local dext = -- Extra bits for distance codes 0..29
	{
		[0] = 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6,
		7, 7, 8, 8, 9, 9, 10, 10, 11, 11,
		12, 12, 13, 13
	}

local order = -- Permutation of code length codes
	{
		16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 
		11, 4, 12, 3, 13, 2, 14, 1, 15
	}

-- Fixed literal table for BTYPE_FIXED_HUFFMAN
local fixedLit = {0, 8, 144, 9, 256, 7, 280, 8, 288}

-- Fixed distance table for BTYPE_FIXED_HUFFMAN
local fixedDist = {0, 5, 32}

local function createState(bitStream)
	local state = 
		{
			Output = bitStream;
			Window = {};
			Pos = 1;
		}

	return state
end

local function write(state, byte)
	local pos = state.Pos
	state.Output(byte)
	state.Window[pos] = byte
	state.Pos = pos % 32768 + 1  -- 32K
end

local function memoize(fn)
	local meta = {}
	local memoizer = setmetatable({}, meta)

	function meta:__index(k)
		local v = fn(k)
		memoizer[k] = v

		return v
	end

	return memoizer
end

-- small optimization (lookup table for powers of 2)
local pow2 = memoize(function (n) 
	return 2 ^ n 
end)

-- weak metatable marking objects as bitstream type
local isBitStream = setmetatable({}, { __mode = 'k' })

local function createBitStream(reader)
	local buffer = 0
	local bitsLeft = 0

	local stream = {}
	isBitStream[stream] = true

	function stream:GetBitsLeft()
		return bitsLeft
	end

	function stream:Read(count)
		count = count or 1

		while bitsLeft < count do
			local byte = reader:ReadByte()

			if not byte then 
				return 
			end

			buffer = buffer + lshift(byte, bitsLeft)
			bitsLeft = bitsLeft + 8
		end

		local bits

		if count == 0 then
			bits = 0
		elseif count == 32 then
			bits = buffer
			buffer = 0
		else
			bits = band(buffer, rshift(2^32 - 1, 32 - count))
			buffer = rshift(buffer, count)
		end

		bitsLeft = bitsLeft - count
		return bits
	end

	return stream
end

local function getBitStream(obj)
	if isBitStream[obj] then
		return obj
	end

	return createBitStream(obj)
end

local function sortHuffman(a, b)
	return a.NumBits == b.NumBits and a.Value < b.Value or a.NumBits < b.NumBits
end

local function msb(bits, numBits)
	local res = 0

	for i = 1, numBits do
		res = lshift(res, 1) + band(bits, 1)
		bits = rshift(bits, 1)
	end

	return res
end

local function createHuffmanTable(init, isFull)
	local hTable = {}

	if isFull then
		for val, numBits in pairs(init) do
			if numBits ~= 0 then
				hTable[#hTable + 1] = 
					{
						Value = val;
						NumBits = numBits;
					}
			end
		end
	else
		for i = 1, #init - 2, 2 do
			local firstVal = init[i]

			local numBits = init[i + 1]
			local nextVal = init[i + 2]

			if numBits ~= 0 then
				for val = firstVal, nextVal - 1 do
					hTable[#hTable + 1] = 
						{
							Value = val;
							NumBits = numBits;
						}
				end
			end
		end
	end

	table.sort(hTable, sortHuffman)

	local code = 1
	local numBits = 0

	for i, slide in ipairs(hTable) do
		if slide.NumBits ~= numBits then
			code = code * pow2[slide.NumBits - numBits]
			numBits = slide.NumBits
		end

		slide.Code = code
		code = code + 1
	end

	local minBits = math.huge
	local look = {}

	for i, slide in ipairs(hTable) do
		minBits = math.min(minBits, slide.NumBits)
		look[slide.Code] = slide.Value
	end

	local firstCode = memoize(function (bits) 
		return pow2[minBits] + msb(bits, minBits) 
	end)

	function hTable:Read(bitStream)
		local code = 1 -- leading 1 marker
		local numBits = 0

		while true do
			if numBits == 0 then  -- small optimization (optional)
				local index = bitStream:Read(minBits)
				numBits = numBits + minBits
				code = firstCode[index]
			else
				local bit = bitStream:Read()
				numBits = numBits + 1
				code = code * 2 + bit -- MSB first
			end

			local val = look[code]

			if val then
				return val
			end
		end
	end

	return hTable
end

local function parseZlibHeader(bitStream)
	-- Compression Method
	local cm = bitStream:Read(4)

	-- Compression info
	local cinfo = bitStream:Read(4)  

	-- FLaGs: FCHECK (check bits for CMF and FLG)   
	local fcheck = bitStream:Read(5)

	-- FLaGs: FDICT (present dictionary)
	local fdict = bitStream:Read(1)

	-- FLaGs: FLEVEL (compression level)
	local flevel = bitStream:Read(2)

	-- CMF (Compresion Method and flags)
	local cmf = cinfo * 16  + cm

	-- FLaGs
	local flg = fcheck + fdict * 32 + flevel * 64 

	if cm ~= 8 then -- not "deflate"
		error("[ERROR]: Unrecognized image Compression Method: " .. tostring(cm))
	end

	if cinfo > 7 then
		error("[ERROR]: Invalid image Window Size: cinfo -> " .. tostring(cinfo))
	end

	local windowSize = 2 ^ (cinfo + 8)

	if (cmf * 256 + flg) % 31 ~= 0 then
		error("[ERROR]: Invalid image header (bad fcheck sum)")
	end

	if fdict == 1 then
		error("[TODO]: - FDICT not currently implemented")
	end

	return windowSize
end

local function parseHuffmanTables(bitStream)
	local numLits  = bitStream:Read(5) -- # of literal/length codes - 257
	local numDists = bitStream:Read(5) -- # of distance codes - 1
	local numCodes = bitStream:Read(4) -- # of code length codes - 4

	local codeLens = {}

	for i = 1, numCodes + 4 do
		local index = order[i]
		codeLens[index] = bitStream:Read(3)
	end

	codeLens = createHuffmanTable(codeLens, true)

	local function decode(numCodes)
		local init = {}
		local numBits
		local val = 0

		while val < numCodes do
			local codeLen = codeLens:Read(bitStream)
			local numRepeats

			if codeLen <= 15 then
				numRepeats = 1
				numBits = codeLen
			elseif codeLen == 16 then
				numRepeats = 3 + bitStream:Read(2)
			elseif codeLen == 17 then
				numRepeats = 3 + bitStream:Read(3)
				numBits = 0
			elseif codeLen == 18 then
				numRepeats = 11 + bitStream:Read(7)
				numBits = 0
			end

			for i = 1, numRepeats do
				init[val] = numBits
				val = val + 1
			end
		end

		return createHuffmanTable(init, true)
	end

	local numLitCodes = numLits + 257
	local numDistCodes = numDists + 1

	local litTable = decode(numLitCodes)
	local distTable = decode(numDistCodes)

	return litTable, distTable
end

local function parseCompressedItem(bitStream, state, litTable, distTable)
	local val = litTable:Read(bitStream)

	if val < 256 then -- literal
		write(state, val)
	elseif val == 256 then -- end of block
		return true
	else
		local lenBase = lens[val - 257]
		local numExtraBits = lext[val - 257]

		local extraBits = bitStream:Read(numExtraBits)
		local len = lenBase + extraBits

		local distVal = distTable:Read(bitStream)
		local distBase = dists[distVal]

		local distNumExtraBits = dext[distVal]
		local distExtraBits = bitStream:Read(distNumExtraBits)

		local dist = distBase + distExtraBits

		for i = 1, len do
			local pos = (state.Pos - 1 - dist) % 32768 + 1
			local byte = assert(state.Window[pos], "invalid distance")
			write(state, byte)
		end
	end

	return false
end

local function parseBlock(bitStream, state)
	local bFinal = bitStream:Read(1)
	local bType = bitStream:Read(2)

	if bType == BTYPE_NO_COMPRESSION then
		local left = bitStream:GetBitsLeft()
		bitStream:Read(left)

		local len = bitStream:Read(16)
		local nlen = bitStream:Read(16)

		for i = 1, len do
			local byte = bitStream:Read(8)
			write(state, byte)
		end
	elseif bType == BTYPE_FIXED_HUFFMAN or bType == BTYPE_DYNAMIC_HUFFMAN then
		local litTable, distTable

		if bType == BTYPE_DYNAMIC_HUFFMAN then
			litTable, distTable = parseHuffmanTables(bitStream)
		else
			litTable = createHuffmanTable(fixedLit)
			distTable = createHuffmanTable(fixedDist)
		end

		repeat until parseCompressedItem(bitStream, state, litTable, distTable)
	else
		error("[ERROR]: Unrecognized compression type.")
	end

	return bFinal ~= 0
end

function Deflate:Inflate(io)
	local state = createState(io.Output)
	local bitStream = getBitStream(io.Input)

	repeat until parseBlock(bitStream, state)
end

function Deflate:InflateZlib(io)
	local bitStream = getBitStream(io.Input)
	local windowSize = parseZlibHeader(bitStream)

	self:Inflate
	{
		Input = bitStream;
		Output = io.Output;
	}

	local bitsLeft = bitStream:GetBitsLeft()
	bitStream:Read(bitsLeft)
end

local Unfilter = {}

function Unfilter:None(scanline, pixels, bpp, row)
	for i = 1, #scanline do
		pixels[row][i] = scanline[i]
	end
end

function Unfilter:Sub(scanline, pixels, bpp, row)
	for i = 1, bpp do
		pixels[row][i] = scanline[i]
	end

	for i = bpp + 1, #scanline do
		local x = scanline[i]
		local a = pixels[row][i - bpp]
		pixels[row][i] = bit32.band(x + a, 0xFF)
	end
end

function Unfilter:Up(scanline, pixels, bpp, row)
	if row > 1 then
		local upperRow = pixels[row - 1]

		for i = 1, #scanline do
			local x = scanline[i]
			local b = upperRow[i]
			pixels[row][i] = bit32.band(x + b, 0xFF)
		end
	else
		self:None(scanline, pixels, bpp, row)
	end
end

function Unfilter:Average(scanline, pixels, bpp, row)
	if row > 1 then
		for i = 1, bpp do
			local x = scanline[i]
			local b = pixels[row - 1][i]

			b = bit32.rshift(b, 1)
			pixels[row][i] = bit32.band(x + b, 0xFF)
		end

		for i = bpp + 1, #scanline do
			local x = scanline[i]
			local b = pixels[row - 1][i]

			local a = pixels[row][i - bpp]
			local ab = bit32.rshift(a + b, 1)

			pixels[row][i] = bit32.band(x + ab, 0xFF)
		end
	else
		for i = 1, bpp do
			pixels[row][i] = scanline[i]
		end

		for i = bpp + 1, #scanline do
			local x = scanline[i]
			local b = pixels[row - 1][i]

			b = bit32.rshift(b, 1)
			pixels[row][i] = bit32.band(x + b, 0xFF)
		end
	end
end

function Unfilter:Paeth(scanline, pixels, bpp, row)
	if row > 1 then
		local pr

		for i = 1, bpp do
			local x = scanline[i]
			local b = pixels[row - 1][i]
			pixels[row][i] = bit32.band(x + b, 0xFF)
		end

		for i = bpp + 1, #scanline do
			local a = pixels[row][i - bpp]
			local b = pixels[row - 1][i]
			local c = pixels[row - 1][i - bpp]

			local x = scanline[i]
			local p = a + b - c

			local pa = math.abs(p - a)
			local pb = math.abs(p - b)
			local pc = math.abs(p - c)

			if pa <= pb and pa <= pc then
				pr = a
			elseif pb <= pc then
				pr = b
			else
				pr = c
			end

			pixels[row][i] = bit32.band(x + pr, 0xFF)
		end
	else
		self:Sub(scanline, pixels, bpp, row)
	end
end


local BinaryReader = {}
BinaryReader.__index = BinaryReader

function BinaryReader.new(buffer)
	local reader = 
		{
			Position = 1;
			Buffer = buffer;
			Length = #buffer;
		}

	return setmetatable(reader, BinaryReader)
end

function BinaryReader:ReadByte()
	local buffer = self.Buffer
	local pos = self.Position

	if pos <= self.Length then
		local result = buffer:sub(pos, pos)
		self.Position = pos + 1

		return result:byte()
	end
end

function BinaryReader:ReadBytes(count, asArray)
	local values = {}

	for i = 1, count do
		values[i] = self:ReadByte()
	end

	if asArray then
		return values
	end

	return unpack(values)
end

function BinaryReader:ReadAllBytes()
	return self:ReadBytes(self.Length, true)
end

function BinaryReader:IterateBytes()
	return function ()
		return self:ReadByte()
	end
end

function BinaryReader:TwosComplementOf(value, numBits)
	if value >= (2 ^ (numBits - 1)) then
		value = value - (2 ^ numBits)
	end

	return value
end

function BinaryReader:ReadUInt16()
	local upper, lower = self:ReadBytes(2)
	return (upper * 256) + lower
end

function BinaryReader:ReadInt16()
	local unsigned = self:ReadUInt16()
	return self:TwosComplementOf(unsigned, 16)
end

function BinaryReader:ReadUInt32()
	local upper = self:ReadUInt16()
	local lower = self:ReadUInt16()

	return (upper * 65536) + lower
end

function BinaryReader:ReadInt32()
	local unsigned = self:ReadUInt32()
	return self:TwosComplementOf(unsigned, 32)
end

function BinaryReader:ReadString(length)
	if length == nil then
		length = self:ReadByte()
	end

	local pos = self.Position
	local nextPos = math.min(self.Length, pos + length)

	local result = self.Buffer:sub(pos, nextPos - 1)
	self.Position = nextPos

	return result
end

function BinaryReader:ForkReader(length)
	local chunk = self:ReadString(length)
	return BinaryReader.new(chunk)
end


local function getBytesPerPixel(colorType)
	if colorType == 0 or colorType == 3 then
		return 1
	elseif colorType == 4 then
		return 2
	elseif colorType == 2 then
		return 3
	elseif colorType == 6 then
		return 4
	else
		return 0
	end
end

local function clampInt(value, min, max)
	local num = tonumber(value) or 0
	num = math.floor(num + .5)

	return math.clamp(num, min, max)
end

local function indexBitmap(file, x, y)
	local width = file.Width
	local height = file.Height

	local x = clampInt(x, 1, width) 
	local y = clampInt(y, 1, height)

	local bitmap = file.Bitmap
	local bpp = file.BytesPerPixel

	local i0 = ((x - 1) * bpp) + 1
	local i1 = i0 + bpp

	return bitmap[y], i0, i1
end

function PNG:GetPixel(t,x, y)
	local row, i0, i1 = indexBitmap(t, x, y)
	local colorType = t.ColorType
	self = t;

	local color, alpha do
		if colorType == 0 then
			local gray = unpack(row, i0, i1)
			color = Color3.fromHSV(0, 0, gray)
			alpha = 255
		elseif colorType == 2 then
			local r, g, b = unpack(row, i0, i1)
			color = Color3.fromRGB(r, g, b)
			alpha = 255
		elseif colorType == 3 then
			local palette = self.Palette
			local alphaData = self.AlphaData

			local index = unpack(row, i0, i1)
			index = index + 1

			if palette then
				color = palette[index]
			end

			if alphaData then
				alpha = alphaData[index]
			end
		elseif colorType == 4 then
			local gray, a = unpack(row, i0, i1)
			color = Color3.fromHSV(0, 0, gray)
			alpha = a
		elseif colorType == 6 then
			local r, g, b, a = unpack(row, i0, i1)
			color = Color3.fromRGB(r, g, b, a)
			alpha = a
		end
	end

	if not color then
		color = Color3.new()
	end

	if not alpha then
		alpha = 255
	end

	return color, alpha
end

function PNG.new(buffer)
	-- Create the reader.
	local reader = BinaryReader.new(buffer)

	-- Create the file object.
	local file =
		{
			Chunks = {};
			Metadata = {};

			Reading = true;
			ZlibStream = "";
		}

	-- Verify the file header.
	local header = reader:ReadString(8)

	if header ~= "\137PNG\r\n\26\n" then
		error("[ERROR]: Input data is not a PNG file.")
	end

	while file.Reading do
		local length = reader:ReadInt32()
		local chunkType = reader:ReadString(4)

		local data, crc

		if length > 0 then
			data = reader:ForkReader(length)
			crc = reader:ReadUInt32()
		end

		local chunk = 
			{
				Length = length;
				Type = chunkType;

				Data = data;
				CRC = crc;
			}

		local handler = chunks[chunkType];

		if handler then
			handler(file, chunk)
		end

		table.insert(file.Chunks, chunk)
	end

	-- Decompress the zlib stream.
	local success, response = pcall(function ()
		local result = {}
		local index = 0

		Deflate:InflateZlib
		{
			Input = BinaryReader.new(file.ZlibStream);

			Output = function (byte)
				index = index + 1
				result[index] = string.char(byte)
			end
		}

		return table.concat(result)
	end)

	if not success then
		error("[ERROR]: Unable to unpack PNG data. Response: " .. tostring(response))
	end

	-- Grab expected info from the file.

	local width = file.Width
	local height = file.Height

	local bitDepth = file.BitDepth
	local colorType = file.ColorType

	local buffer = BinaryReader.new(response)
	file.ZlibStream = nil

	local bitmap = {}
	file.Bitmap = bitmap

	local channels = getBytesPerPixel(colorType)
	file.NumChannels = channels

	local bpp = math.max(1, channels * (bitDepth / 8))
	file.BytesPerPixel = bpp

	-- Unfilter the buffer and 
	-- load it into the bitmap.

	for row = 1, height do	
		local filterType = buffer:ReadByte()
		local scanline = buffer:ReadBytes(width * bpp, true)

		bitmap[row] = {}

		if filterType == 0 then
			-- None
			Unfilter:None(scanline, bitmap, bpp, row)
		elseif filterType == 1 then
			-- Sub
			Unfilter:Sub(scanline, bitmap, bpp, row)
		elseif filterType == 2 then
			-- Up
			Unfilter:Up(scanline, bitmap, bpp, row)
		elseif filterType == 3 then
			-- Average
			Unfilter:Average(scanline, bitmap, bpp, row)
		elseif filterType == 4 then
			-- Paeth
			Unfilter:Paeth(scanline, bitmap, bpp, row)
		end
	end

	return setmetatable(file, PNG)
end

local lp = game.Players.LocalPlayer
local bp = lp:WaitForChild("Backpack")
local charr = lp.Character
local uis = game:GetService("UserInputService")
local val = 0
local size = 0.2

local s1 = listfiles("PNGLoader")
local png

local ImagePicker = Instance.new("ScreenGui")
local Holder = Instance.new("Frame")
local List = Instance.new("ScrollingFrame")
local Ignore = Instance.new("UIListLayout")
local Ignore_2 = Instance.new("UICorner")
local Link = Instance.new("TextBox")
local UICorner = Instance.new("UICorner")
local Stuff = Instance.new("Folder")
local Examp = Instance.new("TextButton")
local UICorner_2 = Instance.new("UICorner")

ImagePicker.Name = "ImagePicker"
ImagePicker.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
ImagePicker.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

Holder.Name = "Holder"
Holder.Parent = ImagePicker
Holder.BackgroundColor3 = Color3.fromRGB(58, 58, 58)
Holder.BorderSizePixel = 0
Holder.Position = UDim2.new(0, 0, 0.693858325, 0)
Holder.Size = UDim2.new(0.0735294148, 0, 0.275862068, 0)

List.Name = "List"
List.Parent = Holder
List.Active = true
List.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
List.BackgroundTransparency = 1.000
List.Size = UDim2.new(1, 0, 1, 0)
List.CanvasSize = UDim2.new(0, 0, 4, 0)
List.ScrollBarThickness = 8

Ignore.Name = "Ignore"
Ignore.Parent = List
Ignore.SortOrder = Enum.SortOrder.LayoutOrder
Ignore.Padding = UDim.new(0.00499999989, 0)

Ignore_2.CornerRadius = UDim.new(0.0500000007, 0)
Ignore_2.Name = "Ignore"
Ignore_2.Parent = Holder

Link.Name = "Link"
Link.Parent = Holder
Link.BackgroundColor3 = Color3.fromRGB(58, 58, 58)
Link.BorderSizePixel = 0
Link.Position = UDim2.new(0, 0, 1.00912189, 0)
Link.Size = UDim2.new(1, 0, 0.100641757, 0)
Link.Font = Enum.Font.SourceSans
Link.PlaceholderColor3 = Color3.fromRGB(183, 186, 186)
Link.PlaceholderText = "PNG Link here"
Link.Text = ""
Link.TextColor3 = Color3.fromRGB(255, 255, 255)
Link.TextScaled = true
Link.TextSize = 14.000
Link.TextWrapped = true

UICorner.CornerRadius = UDim.new(0.200000003, 0)
UICorner.Parent = Link

Stuff.Name = "Stuff"
Stuff.Parent = ImagePicker

Examp.Name = "Examp"
Examp.Parent = Stuff
Examp.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
Examp.BorderSizePixel = 0
Examp.Size = UDim2.new(0.899999976, 0, 0.0250000004, 0)
Examp.Visible = false
Examp.Font = Enum.Font.FredokaOne
Examp.Text = "Name"
Examp.TextColor3 = Color3.fromRGB(255, 255, 255)
Examp.TextScaled = true
Examp.TextSize = 14.000
Examp.TextWrapped = true

UICorner_2.CornerRadius = UDim.new(0.200000003, 0)
UICorner_2.Parent = Examp

wait(1.5)
local BufferData
local Selected = false

for i = 1,#s1 do
	local s2 = (s1[i]):split('\\')
	if tostring(s2[2]):find(".png") then
		local nb = Examp:Clone()
		nb.Visible = true
		nb.Parent = List
		nb.Text = s2[2]

		nb.MouseButton1Click:Connect(function()
			BufferData = readfile("PNGLoader\\"..s2[2])
			ImagePicker:Destroy()

			png = PNG.new(BufferData)

			Selected = true
		end)
	end
end

Link.FocusLost:Connect(function()
	if Link.Text ~= "" then
		local worked,er = pcall(function()
			BufferData = game:GetService("HttpService"):GetAsync(Link.Text)
			png = PNG.new(BufferData)
		end)
		if worked then
			ImagePicker:Destroy()
			Selected = true
		else
			warn("PNG LINK FAILED TO LOAD make sure it is a PNG and not a jpeg and if the hosting your using is not working post in discord and copy original link")
		end
	end
end)

repeat
	wait(0.1)
until Selected == true

print("png fully converted")

local maxRayDistance = 500
local Placed = false

local Preview = Instance.new("Part",workspace)
Preview.Anchored = true
Preview.CanCollide = false
Preview.Transparency = 0.75
Preview.Color = Color3.fromRGB(255,0,0)
Preview.Material = Enum.Material.Neon
Preview.Size = Vector3.new(png.Width*size*0.45,png.Height*size*0.45,0.1)

local dec = Instance.new("Decal",Preview)
dec.Texture = "http://www.roblox.com/asset/?id=160550285"
dec.Color3 = Color3.fromRGB(0,100,255)
dec.Face = Enum.NormalId.Front

local SB = Instance.new("SelectionBox",Preview)
SB.Adornee = Preview
SB.Color3 = Color3.fromRGB(255,0,0)
SB.LineThickness = 0.025
SB.Visible = false

local CF
local rot = CFrame.Angles(0,0,0)
local offsetCF = CFrame.new(0,0,-0.2)

local function getRayCollision(x,y)
	local cam = workspace.CurrentCamera
	local unitRay = cam:ScreenPointToRay(x,y)
	local raypar = RaycastParams.new()
	raypar.FilterDescendantsInstances = {charr,Preview}
	raypar.FilterType = Enum.RaycastFilterType.Blacklist
	local rayResult = workspace:Raycast(unitRay.Origin, unitRay.Direction * maxRayDistance,raypar)
	if (rayResult) then
		local instance = rayResult.Instance
		local pos = rayResult.Position

		return pos,instance or nil,nil,nil;
	end
end

updater = uis.InputChanged:Connect(function(io)
	if (io.UserInputType == Enum.UserInputType.MouseMovement) then
		local pos,ins = getRayCollision(io.Position.X, io.Position.Y)
		print(pos,ins)
		if pos ~= nil then
			CF = CFrame.new(pos)
			Preview.CFrame = CF*rot*offsetCF
		end
	end
end)

keys = uis.InputBegan:Connect(function(io,pro)
	if (io.UserInputType == Enum.UserInputType.Keyboard) then
		if (io.KeyCode == Enum.KeyCode.R) then
			rot = rot*CFrame.Angles(0,math.rad(90),0)
			Preview.CFrame = CF*rot*offsetCF
		elseif (io.KeyCode == Enum.KeyCode.T) then
			rot = rot*CFrame.Angles(math.rad(90),0,0)
			Preview.CFrame = CF*rot*offsetCF
		elseif (io.KeyCode == Enum.KeyCode.Y) then
			rot = rot*CFrame.Angles(0,0,math.rad(90))
			Preview.CFrame = CF*rot*offsetCF
		end
	end
	if (io.UserInputType == Enum.UserInputType.MouseButton1) then
		Preview.Transparency = 1
		SB.Visible = true
		dec.Transparency = 0.95
		updater:Disconnect()
		Placed = true
		keys:Disconnect()
	end
end)

repeat
	wait(0.1)
until Placed == true

print("PNG Info | (-) Size = "..png.Width.."x"..png.Height.." (-) Pixels = "..png.Width*png.Height)

local count = 0
local counted = 1
local septabs = {[1] = {}}
local skip = false

for x = 1,png.Width do
	wait()
	for y = 1,png.Height do
		skip = false
		CColor,alpha  = png:GetPixel(png,x,y)
		if alpha >= 0 and alpha <= 10 then
			skip = true
		end

		if skip == false then
			if count >= 50 then
				counted = counted + 1
				count = 0
				table.insert(septabs,{})
			end

			rnggen = {
				["scale"] = size,
				["cframe"] = Preview.CFrame*CFrame.new(png.Width*size/2 *0.45 - x*size*0.45,png.Height*size/2*0.45 - y*size*0.45,y*0.0002 + x*0.0002)*CFrame.Angles(math.rad(-90),math.rad(0),math.rad(0)),
				["color"] = CColor,
				["layer"] = 20
			}
			
			table.insert(septabs[counted],rnggen)

			count = count + 1
		end
	end
end

print("Table Setup")

local needre = false

local pixcheck = function(tabb,expected)
    needre = false
    if #tabb > 1 and typeof(tabb) == "table" then
        for i,v in pairs(tabb) do
            for l,k in pairs(expected) do
                if (v.CFrame.Position - k.cframe.Position).Magnitude <= 0.01 and k ~= "Placed" then
                    k = "Placed"
                    needre = false
                else
                    needre = true
                end
            end
        end
    elseif #tabb <= 1 then
        needre = true
    end
    if needre == true then
        return expected
    end
end

local SprayPaint = charr:FindFirstChild("SprayPaint") or bp:FindFirstChild("SprayPaint")
local junk = {}
local ToCheck = {}
local retry = {}

a=hookfunction(getrenv().math.random,function(...)
    local Args = {...}
    if tonumber(Args[1]) == 300000 and tonumber(Args[2]) == 400000 then
        return 300000
    end
    return a(...)
end)

local function Paint(Pixels)
	for i, Line in pairs(Pixels) do
	    junk = {
            [1] = 300000, -- spoofed junk
            [2] = Line
        }
        print(junk)
        for i,v in pairs(junk) do
            print(i,v)
            if typeof(v) == "table" then
                for l,k in pairs(v) do
                    print(l,k)
                end
            end
        end
        
        for l,k in pairs(Line) do
            new = Instance.new("Part",workspace)
            new.Anchored = true
            new.Size = Vector3.new(0.2,0.001,0.2)
            new.CanCollide = false
            new.Transparency = 0.75
            new.CFrame = k.cframe
            new.Color = k.color
        end
        wait(0.05)
		coroutine.wrap(function() 
			SprayPaint.SendPaintInfo:InvokeServer(unpack(junk))
		end)()
		wait(0.5)
		info = pixcheck(ToCheck,Line)
		table.insert(retry,info)
		ToCheck = {}
		junk = {}
	end
end

print("starting creation")

con = game:GetService("Workspace").PaintFolder:FindFirstChild(game.Players.LocalPlayer.Name).ChildAdded:Connect(function(chi)
    if chi:IsA("BasePart") then
        table.insert(ToCheck,chi)
    end
end)

Paint(septabs)
wait(1)
Paint(retry)

print("script finished")
con:Disconnect()
Preview:Destroy()
