require 'sinatra'
require 'json'
require 'net/http'

FLAG_MAPPING = {
  'AUD' => 'australia-flag',
  'AZN' => 'azerbaijan-flag',
  'GBP' => 'united-kingdom-flag',
  'AMD' => 'armenia-flag',
  'BYN' => 'belarus-flag',
  'BGN' => 'bulgaria-flag',
  'BRL' => 'brazil-flag',
  'HUF' => 'hungary-flag',
  'VND' => 'vietnam-flag',
  'HKD' => 'hong-kong-flag',
  'GEL' => 'georgia-flag',
  'DKK' => 'denmark-flag',
  'AED' => 'united-arab-emirates-flag',
  'USD' => 'united-states-flag',
  'EUR' => 'germany-flag',
  'EGP' => 'egypt-flag',
  'INR' => 'india-flag',
  'IDR' => 'indonesia-flag',
  'KZT' => 'kazakhstan-flag',
  'CAD' => 'canada-flag',
  'QAR' => 'qatar-flag',
  'KGS' => 'kyrgyzstan-flag',
  'CNY' => 'china-flag',
  'MDL' => 'moldova-flag',
  'NZD' => 'new-zealand-flag',
  'NOK' => 'norway-flag',
  'PLN' => 'poland-flag',
  'RON' => 'romania-flag',
  'SGD' => 'singapore-flag',
  'TJS' => 'tajikistan-flag',
  'THB' => 'thailand-flag',
  'TRY' => 'turkey-flag',
  'TMT' => 'turkmenistan-flag',
  'UZS' => 'uzbekistan-flag',
  'UAH' => 'ukraine-flag',
  'CZK' => 'czechia-flag',
  'SEK' => 'sweden-flag',
  'CHF' => 'switzerland-flag',
  'RSD' => 'serbia-flag',
  'ZAR' => 'south-africa-flag',
  'KRW' => 'south-korea-flag',
  'JPY' => 'japan-flag',
  'IRR' => 'iran-flag',
  'SAR' => 'saudi-arabia-flag',
  'BDT' => 'bangladesh-flag',
  'BHD' => 'bahrain-flag',
  'DZD' => 'algeria-flag',
  'BOB' => 'bolivia-flag',
  'CUP' => 'cuba-flag',
  'ETB' => 'ethiopia-flag',
  'MMK' => 'myanmar-flag',
  'NGN' => 'nigeria-flag',
  'OMR' => 'oman-flag',
}

configure do
  set :public_folder, 'public'
  set :bind, '0.0.0.0'
end

get '/' do
  content_type :json
  { 
    status: 'API работает', 
    endpoints: {
      currencies: '/api/currencies',
      flag: '/flags/:country_name'
    }
  }.to_json
end

get '/api/currencies' do
  content_type :json
  
  begin
    uri = URI('https://www.cbr-xml-daily.ru/daily_json.js')
    response = Net::HTTP.get(uri)
    cb_data = JSON.parse(response)
    
    # Динамически определяем базовый URL
    base_url = "#{request.scheme}://#{request.host_with_port}"
    
    result = cb_data['Valute'].map do |code, currency|
      flag_url = if FLAG_MAPPING[code]
        "#{base_url}/flags/#{FLAG_MAPPING[code]}"  # <- Вот это изменение!
      else
        nil
      end
      
      {
        charCode: code,
        numCode: currency['NumCode'],
        name: currency['Name'],
        value: currency['Value'],
        nominal: currency['Nominal'],
        previous: currency['Previous'],
        flag: flag_url
      }
    end
    
    {
      date: cb_data['Date'],
      timestamp: cb_data['Timestamp'],
      currencies: result
    }.to_json
    
  rescue => e
    status 500
    { error: e.message }.to_json
  end
end

get '/flags/:country_name' do
  content_type 'image/png'
  
  flag_dir = File.join(settings.public_folder, params[:country_name])
  
  if File.directory?(flag_dir)
    raster_dir = File.join(flag_dir, 'raster')
    
    if File.directory?(raster_dir)
      # Ищем файл 320px
      png_files = Dir.glob(File.join(raster_dir, '*-320px-*.png'))
      
      # Если не нашли 320px, берём любой PNG
      png_files = Dir.glob(File.join(raster_dir, '*.png')) if png_files.empty?
      
      if png_files.any?
        send_file png_files.first
      else
        status 404
        content_type :json
        { error: 'Flag image not found' }.to_json
      end
    else
      status 404
      content_type :json
      { error: 'Raster directory not found' }.to_json
    end
  else
    status 404
    content_type :json
    { error: "Flag directory not found: #{flag_dir}" }.to_json
  end
end