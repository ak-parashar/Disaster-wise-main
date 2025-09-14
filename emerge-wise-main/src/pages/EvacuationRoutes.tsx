import { useState } from "react";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { Input } from "@/components/ui/input";
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select";
import { Progress } from "@/components/ui/progress";
import { MapPin, Clock, Users, Navigation, Filter, Search, Route, AlertTriangle, CheckCircle } from "lucide-react";
import evacuationIcon from "@/assets/evacuation-icon.jpg";
import { useEvacuationRoutes } from "@/hooks/useEvacuationRoutes";

const EvacuationRoutes = () => {
  const [searchTerm, setSearchTerm] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const { routes, loading, error } = useEvacuationRoutes();

  const getStatusColor = (status: string) => {
    switch (status.toLowerCase()) {
      case "open": return "bg-alert-safe text-alert-safe-foreground";
      case "congested": return "bg-alert-warning text-alert-warning-foreground";
      case "closed": return "bg-alert-critical text-alert-critical-foreground";
      default: return "bg-secondary text-secondary-foreground";
    }
  };

  const getDifficultyColor = (difficulty: string) => {
    switch (difficulty.toLowerCase()) {
      case "easy": return "text-alert-safe";
      case "moderate": return "text-alert-warning";
      case "difficult": return "text-alert-critical";
      default: return "text-muted-foreground";
    }
  };

  const filteredRoutes = routes.filter(route => {
    const matchesSearch = route.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
                         route.from_location.toLowerCase().includes(searchTerm.toLowerCase()) ||
                         route.to_location.toLowerCase().includes(searchTerm.toLowerCase());
    const matchesStatus = statusFilter === "all" || route.current_status === statusFilter;
    return matchesSearch && matchesStatus;
  });

  const routeStats = {
    total: routes.length,
    open: routes.filter(r => r.current_status === 'open').length,
    congested: routes.filter(r => r.current_status === 'congested').length,
    closed: routes.filter(r => r.current_status === 'closed').length,
    aiOptimized: routes.filter(r => r.ai_optimized).length,
  };

  if (loading) {
    return (
      <div className="space-y-8">
        <div className="text-center py-12">
          <div className="text-xl">Loading evacuation routes...</div>
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="space-y-8">
        <div className="text-center py-12">
          <div className="text-xl text-red-600">Error loading routes: {error}</div>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-8">
      {/* Header */}
      <div className="flex flex-col md:flex-row gap-4 items-start md:items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold flex items-center gap-2">
            <img src={evacuationIcon} alt="Evacuation Routes" className="h-8 w-8 rounded" />
            Evacuation Routes
          </h1>
          <p className="text-muted-foreground">
            AI-optimized safe evacuation paths and real-time route conditions
          </p>
        </div>
        <Button className="bg-primary hover:bg-primary/90">
          <Navigation className="h-4 w-4 mr-2" />
          Get Directions
        </Button>
      </div>

      {/* Map Placeholder & Quick Actions */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Interactive Map */}
        <div className="lg:col-span-2">
          <Card>
            <CardHeader>
              <CardTitle>Interactive Evacuation Map</CardTitle>
              <CardDescription>Real-time route visualization with AI optimization</CardDescription>
            </CardHeader>
            <CardContent className="p-0">
              <div className="h-96 bg-gradient-to-br from-blue-50 to-green-50 rounded-b-lg relative overflow-hidden">
                <div className="absolute inset-0 flex items-center justify-center">
                  <div className="text-center space-y-4">
                    <MapPin className="h-16 w-16 text-primary mx-auto" />
                    <div>
                      <h3 className="text-lg font-semibold">Interactive Map Integration</h3>
                      <p className="text-muted-foreground">
                        Real-time evacuation route visualization with live traffic and hazard data
                      </p>
                    </div>
                    <Button>Load Interactive Map</Button>
                  </div>
                </div>
                
                {/* Sample route indicators */}
                <div className="absolute top-4 left-4 space-y-2">
                  <div className="flex items-center gap-2 bg-white/80 px-3 py-1 rounded-full text-sm">
                    <div className="w-3 h-3 rounded-full bg-alert-safe"></div>
                    Open Routes
                  </div>
                  <div className="flex items-center gap-2 bg-white/80 px-3 py-1 rounded-full text-sm">
                    <div className="w-3 h-3 rounded-full bg-alert-warning"></div>
                    Congested Routes
                  </div>
                  <div className="flex items-center gap-2 bg-white/80 px-3 py-1 rounded-full text-sm">
                    <div className="w-3 h-3 rounded-full bg-alert-critical"></div>
                    Closed Routes
                  </div>
                </div>
              </div>
            </CardContent>
          </Card>
        </div>

        {/* Quick Actions & Stats */}
        <div className="space-y-6">
          <Card>
            <CardHeader>
              <CardTitle>Quick Actions</CardTitle>
            </CardHeader>
            <CardContent className="space-y-3">
              <Button className="w-full justify-start" variant="outline">
                <Navigation className="h-4 w-4 mr-2" />
                Find Nearest Route
              </Button>
              <Button className="w-full justify-start" variant="outline">
                <AlertTriangle className="h-4 w-4 mr-2" />
                Report Route Issue
              </Button>
              <Button className="w-full justify-start" variant="outline">
                <Route className="h-4 w-4 mr-2" />
                Plan Custom Route
              </Button>
            </CardContent>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle>Route Statistics</CardTitle>
            </CardHeader>
            <CardContent className="space-y-4">
              <div className="grid grid-cols-2 gap-4 text-center">
                <div>
                  <div className="text-2xl font-bold text-alert-safe">{routeStats.open}</div>
                  <div className="text-xs text-muted-foreground">Open Routes</div>
                </div>
                <div>
                  <div className="text-2xl font-bold text-alert-warning">{routeStats.congested}</div>
                  <div className="text-xs text-muted-foreground">Congested</div>
                </div>
                <div>
                  <div className="text-2xl font-bold text-alert-critical">{routeStats.closed}</div>
                  <div className="text-xs text-muted-foreground">Closed</div>
                </div>
                <div>
                  <div className="text-2xl font-bold text-primary">{routeStats.aiOptimized}</div>
                  <div className="text-xs text-muted-foreground">AI Optimized</div>
                </div>
              </div>
            </CardContent>
          </Card>
        </div>
      </div>

      {/* Search & Filters */}
      <Card>
        <CardContent className="p-4">
          <div className="flex flex-col md:flex-row gap-4">
            <div className="relative flex-1">
              <Search className="h-4 w-4 absolute left-3 top-3 text-muted-foreground" />
              <Input
                placeholder="Search by location or route name..."
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="pl-10"
              />
            </div>
            <Select value={statusFilter} onValueChange={setStatusFilter}>
              <SelectTrigger className="w-full md:w-48">
                <Filter className="h-4 w-4 mr-2" />
                <SelectValue placeholder="Filter by status" />
              </SelectTrigger>
              <SelectContent>
                <SelectItem value="all">All Routes</SelectItem>
                <SelectItem value="open">Open</SelectItem>
                <SelectItem value="congested">Congested</SelectItem>
                <SelectItem value="closed">Closed</SelectItem>
              </SelectContent>
            </Select>
          </div>
        </CardContent>
      </Card>

      {/* Routes List */}
      <div className="space-y-4">
        {filteredRoutes.map((route, index) => (
          <Card 
            key={route.id} 
            className="animate-slide-up border-l-4 border-l-primary hover:shadow-lg transition-all duration-200"
            style={{ animationDelay: `${index * 50}ms` }}
          >
            <CardContent className="p-6">
              <div className="flex flex-col md:flex-row gap-4">
                <div className="flex-1 space-y-4">
                  <div className="flex items-start justify-between">
                    <div>
                      <h3 className="text-lg font-semibold flex items-center gap-2">
                        <Route className="h-5 w-5 text-primary" />
                        {route.name}
                      </h3>
                      <div className="flex items-center gap-2 text-muted-foreground">
                        <MapPin className="h-4 w-4" />
                        <span>{route.from_location} → {route.to_location}</span>
                      </div>
                      <div className="flex items-center gap-4 text-sm text-muted-foreground mt-1">
                        <div className="flex items-center gap-1">
                          <Navigation className="h-4 w-4" />
                          <span>{route.distance_km} km</span>
                        </div>
                        <div className="flex items-center gap-1">
                          <Clock className="h-4 w-4" />
                          <span>{route.estimated_time_minutes} min</span>
                        </div>
                      </div>
                    </div>
                    <div className="flex gap-2 flex-wrap">
                      <Badge className={getStatusColor(route.current_status)}>
                        {route.current_status}
                      </Badge>
                      <Badge variant="outline" className="capitalize">
                        {route.difficulty_level}
                      </Badge>
                      {route.ai_optimized && (
                        <Badge variant="outline" className="bg-blue-50 text-blue-700 border-blue-200">
                          AI Optimized
                        </Badge>
                      )}
                    </div>
                  </div>

                  <div className="flex items-center gap-2 text-sm">
                    <Users className="h-4 w-4" />
                    <span className="font-medium">Capacity:</span>
                    <span>{route.current_usage}/{route.capacity}</span>
                    <div className="w-24 h-2 bg-secondary rounded-full overflow-hidden ml-2">
                      <div 
                        className={`h-full transition-all duration-300 ${
                          route.current_usage / route.capacity > 0.8 
                            ? 'bg-alert-critical' 
                            : route.current_usage / route.capacity > 0.6 
                              ? 'bg-alert-warning'
                              : 'bg-alert-safe'
                        }`}
                        style={{ width: `${(route.current_usage / route.capacity) * 100}%` }}
                      />
                    </div>
                    <span className="text-muted-foreground">
                      ({Math.round((route.current_usage / route.capacity) * 100)}%)
                    </span>
                  </div>

                  <div className="text-xs text-muted-foreground">
                    Last updated: {new Date(route.updated_at).toLocaleString()}
                  </div>
                </div>

                <div className="flex flex-col gap-2 min-w-[120px]">
                  <Button size="sm" className="bg-primary hover:bg-primary/90">
                    <Navigation className="h-4 w-4 mr-2" />
                    Get Directions
                  </Button>
                  <Button variant="outline" size="sm">
                    View Details
                  </Button>
                  <Button variant="outline" size="sm">
                    Report Issue
                  </Button>
                </div>
              </div>
            </CardContent>
          </Card>
        ))}
      </div>

      {filteredRoutes.length === 0 && (
        <Card>
          <CardContent className="p-12 text-center">
            <Route className="h-12 w-12 text-muted-foreground mx-auto mb-4" />
            <h3 className="text-lg font-semibold mb-2">No routes found</h3>
            <p className="text-muted-foreground">
              Try adjusting your search or filter criteria
            </p>
          </CardContent>
        </Card>
      )}
    </div>
  );
};

export default EvacuationRoutes;