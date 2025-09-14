-- Create enum types for better data consistency
CREATE TYPE public.incident_type AS ENUM (
  'flood', 'fire', 'earthquake', 'weather', 'accident', 'hazmat', 'medical', 'other'
);

CREATE TYPE public.severity_level AS ENUM (
  'low', 'medium', 'high', 'critical'
);

CREATE TYPE public.alert_status AS ENUM (
  'active', 'resolved', 'monitoring', 'watch'
);

CREATE TYPE public.resource_type AS ENUM (
  'shelter', 'hospital', 'fire_station', 'police_station', 'emergency_contact'
);

-- Create incident reports table (citizen reports)
CREATE TABLE public.incident_reports (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  type incident_type NOT NULL,
  severity severity_level NOT NULL,
  location TEXT NOT NULL,
  description TEXT NOT NULL,
  contact_info TEXT,
  is_anonymous BOOLEAN DEFAULT false,
  images TEXT[], -- Array of image URLs
  ai_severity_score DECIMAL(3,1), -- AI calculated severity score 0.0-10.0
  verified BOOLEAN DEFAULT false,
  verified_by UUID REFERENCES auth.users(id),
  verified_at TIMESTAMP WITH TIME ZONE,
  status alert_status DEFAULT 'monitoring',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create emergency alerts table
CREATE TABLE public.emergency_alerts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  location TEXT NOT NULL,
  severity severity_level NOT NULL,
  type incident_type NOT NULL,
  ai_severity_score DECIMAL(3,1),
  affected_population TEXT,
  status alert_status DEFAULT 'active',
  created_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create resources table (shelters, hospitals, etc.)
CREATE TABLE public.emergency_resources (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  type resource_type NOT NULL,
  address TEXT NOT NULL,
  phone TEXT,
  email TEXT,
  capacity INTEGER,
  current_occupancy INTEGER DEFAULT 0,
  available BOOLEAN DEFAULT true,
  coordinates POINT, -- Geographic coordinates
  additional_info JSONB, -- Flexible field for extra data
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create evacuation routes table
CREATE TABLE public.evacuation_routes (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  from_location TEXT NOT NULL,
  to_location TEXT NOT NULL,
  route_points JSONB, -- Array of coordinates for the route
  distance_km DECIMAL(10,2),
  estimated_time_minutes INTEGER,
  difficulty_level TEXT, -- easy, moderate, difficult
  current_status TEXT DEFAULT 'open', -- open, closed, congested
  ai_optimized BOOLEAN DEFAULT false,
  capacity INTEGER,
  current_usage INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create user profiles table for admin users
CREATE TABLE public.profiles (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT,
  role TEXT DEFAULT 'user', -- admin, operator, user
  department TEXT,
  phone TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable Row Level Security
ALTER TABLE public.incident_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emergency_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emergency_resources ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.evacuation_routes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Create RLS policies for incident_reports
CREATE POLICY "Anyone can submit incident reports" 
ON public.incident_reports 
FOR INSERT 
WITH CHECK (true);

CREATE POLICY "Public can view verified incident reports" 
ON public.incident_reports 
FOR SELECT 
USING (verified = true OR auth.uid() IS NOT NULL);

CREATE POLICY "Admins can update incident reports" 
ON public.incident_reports 
FOR UPDATE 
USING (
  auth.uid() IN (
    SELECT user_id FROM public.profiles WHERE role IN ('admin', 'operator')
  )
);

-- Create RLS policies for emergency_alerts
CREATE POLICY "Public can view active alerts" 
ON public.emergency_alerts 
FOR SELECT 
USING (true);

CREATE POLICY "Admins can manage alerts" 
ON public.emergency_alerts 
FOR ALL 
USING (
  auth.uid() IN (
    SELECT user_id FROM public.profiles WHERE role IN ('admin', 'operator')
  )
);

-- Create RLS policies for emergency_resources
CREATE POLICY "Public can view available resources" 
ON public.emergency_resources 
FOR SELECT 
USING (true);

CREATE POLICY "Admins can manage resources" 
ON public.emergency_resources 
FOR ALL 
USING (
  auth.uid() IN (
    SELECT user_id FROM public.profiles WHERE role IN ('admin', 'operator')
  )
);

-- Create RLS policies for evacuation_routes
CREATE POLICY "Public can view evacuation routes" 
ON public.evacuation_routes 
FOR SELECT 
USING (true);

CREATE POLICY "Admins can manage evacuation routes" 
ON public.evacuation_routes 
FOR ALL 
USING (
  auth.uid() IN (
    SELECT user_id FROM public.profiles WHERE role IN ('admin', 'operator')
  )
);

-- Create RLS policies for profiles
CREATE POLICY "Users can view their own profile" 
ON public.profiles 
FOR SELECT 
USING (auth.uid() = user_id);

CREATE POLICY "Users can update their own profile" 
ON public.profiles 
FOR UPDATE 
USING (auth.uid() = user_id);

CREATE POLICY "Admins can view all profiles" 
ON public.profiles 
FOR SELECT 
USING (
  auth.uid() IN (
    SELECT user_id FROM public.profiles WHERE role = 'admin'
  )
);

-- Create function to update timestamps
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

-- Create triggers for automatic timestamp updates
CREATE TRIGGER update_incident_reports_updated_at
  BEFORE UPDATE ON public.incident_reports
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_emergency_alerts_updated_at
  BEFORE UPDATE ON public.emergency_alerts
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_emergency_resources_updated_at
  BEFORE UPDATE ON public.emergency_resources
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_evacuation_routes_updated_at
  BEFORE UPDATE ON public.evacuation_routes
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.update_updated_at_column();

-- Create function to handle new user signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (user_id, full_name, role)
  VALUES (
    new.id,
    COALESCE(new.raw_user_meta_data->>'full_name', new.email),
    'user'
  );
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Create trigger for new user signup
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Insert sample emergency resources data
INSERT INTO public.emergency_resources (name, type, address, phone, capacity, current_occupancy, available) VALUES
('Central Emergency Shelter', 'shelter', '123 Main St, Downtown', '+1-555-0101', 200, 45, true),
('City General Hospital', 'hospital', '456 Health Ave', '+1-555-0102', 500, 234, true),
('Riverside Community Center', 'shelter', '789 River Rd', '+1-555-0103', 150, 0, true),
('Metro Fire Station #1', 'fire_station', '321 Fire Ave', '+1-555-0104', NULL, NULL, true),
('Police Headquarters', 'police_station', '654 Justice Blvd', '+1-555-0105', NULL, NULL, true),
('Emergency Coordination Center', 'emergency_contact', '987 Command Center Dr', '+1-555-0106', NULL, NULL, true),
('North Side Shelter', 'shelter', '147 North St', '+1-555-0107', 100, 23, true),
('Regional Medical Center', 'hospital', '258 Medical Plaza', '+1-555-0108', 300, 156, true);

-- Insert sample evacuation routes
INSERT INTO public.evacuation_routes (name, from_location, to_location, distance_km, estimated_time_minutes, difficulty_level, current_status, capacity, current_usage) VALUES
('Downtown to Central Shelter', 'Downtown District', 'Central Emergency Shelter', 5.2, 15, 'easy', 'open', 1000, 234),
('Riverside Evacuation Route', 'Riverside Area', 'North Side Shelter', 3.8, 12, 'easy', 'open', 500, 89),
('Industrial Zone Emergency Exit', 'Industrial Zone', 'Metro Safe Zone', 7.1, 25, 'moderate', 'open', 800, 156),
('Highway 15 Alternate Route', 'Highway 15 Corridor', 'Regional Emergency Center', 12.5, 35, 'moderate', 'congested', 1200, 450),
('Northern Hills Evacuation', 'Northern Hills Area', 'Valley Emergency Shelter', 8.9, 20, 'difficult', 'open', 600, 67);

-- Insert sample emergency alerts
INSERT INTO public.emergency_alerts (title, description, location, severity, type, ai_severity_score, affected_population, status) VALUES
('Flash Flood Warning', 'Heavy rainfall causing rapid water level rise in low-lying areas. Immediate evacuation recommended for residents near riverbanks.', 'Riverside District, Zones 4-7', 'critical', 'flood', 9.2, '~2,500 people', 'active'),
('Severe Weather Alert', 'High winds and thunderstorms approaching. Potential for power outages and property damage.', 'Downtown Area', 'high', 'weather', 7.8, '~8,000 people', 'active'),
('Wildfire Risk Assessment', 'Dry conditions and high winds creating elevated wildfire risk. Fire departments on increased alert status.', 'Northern Hills Area', 'high', 'fire', 8.1, '~3,800 people', 'watch');

-- Insert sample incident reports (some verified, some pending)
INSERT INTO public.incident_reports (type, severity, location, description, contact_info, is_anonymous, verified, ai_severity_score, status) VALUES
('flood', 'critical', 'River Street Bridge', 'Water level rising rapidly under the bridge. Road becoming impassable.', '+1-555-0201', false, true, 8.5, 'active'),
('fire', 'high', '1234 Oak Avenue', 'House fire spreading to neighboring properties. Fire department requested.', '+1-555-0202', false, true, 7.9, 'active'),
('weather', 'medium', 'Central Park Area', 'Large tree fallen across main walkway due to high winds. Blocking emergency access.', NULL, true, false, 5.2, 'monitoring'),
('accident', 'high', 'Highway 15 Mile 23', 'Multi-vehicle accident blocking both lanes. Possible injuries reported.', '+1-555-0203', false, true, 7.1, 'resolved'),
('hazmat', 'medium', 'Industrial Zone B', 'Chemical smell reported near the water treatment facility. Source unknown.', '+1-555-0204', false, false, 4.8, 'monitoring');