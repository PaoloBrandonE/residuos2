import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { MapContainer, TileLayer, Marker, useMapEvents, useMap } from 'react-leaflet';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';

/**
 * Selector de ubicación con Leaflet + OpenStreetMap.
 * - Sin API keys.
 * - Mapa interactivo con zoom, arrastre y clic para seleccionar.
 * - Marcador arrastrable.
 * - Actualiza lat/lng automáticamente vía callback `onUbicacionCambiada`.
 *
 * Props:
 *  - lat / lng          : coordenadas actuales del marcador
 *  - centroInicial      : [lat, lng] para centrar el mapa al montar
 *  - onUbicacionCambiada: callback (lat, lng) cuando el marcador se mueve
 *  - soloLectura        : si true, el mapa es solo visual (sin interacción de selección)
 */

// ── Ícono personalizado (tema oscuro púrpura) ──────────────
const markerIcon = new L.DivIcon({
  className: 'leaflet-marker-custom',
  html: `<div style="
    width:28px;height:28px;
    background: linear-gradient(135deg, #7c3aed, #4c1d95);
    border: 3px solid #fff;
    border-radius: 50% 50% 50% 0;
    transform: rotate(-45deg);
    box-shadow: 0 4px 12px rgba(124,58,237,0.6);
  "></div>`,
  iconSize: [28, 28],
  iconAnchor: [14, 28],
  popupAnchor: [0, -28],
});

interface Props {
  lat: number;
  lng: number;
  centroInicial: [number, number];
  onUbicacionCambiada: (lat: number, lng: number) => void;
  soloLectura?: boolean;
}

// ── Sub-componente: maneja clics en el mapa ─────────────────
function MapClickHandler({ onClick }: { onClick: (lat: number, lng: number) => void }) {
  useMapEvents({
    click(e) {
      onClick(e.latlng.lat, e.latlng.lng);
    },
  });
  return null;
}

// ── Sub-componente: centra el mapa cuando cambia centroInicial ─
function MapCenterUpdater({ centro }: { centro: [number, number] }) {
  const map = useMap();
  const mounted = useRef(false);

  useEffect(() => {
    if (!mounted.current) {
      map.setView(centro, 16, { animate: false });
      mounted.current = true;
    }
  }, [map, centro]);

  return null;
}

export default function SelectorUbicacionMapa({
  lat,
  lng,
  centroInicial,
  onUbicacionCambiada,
  soloLectura = false,
}: Props) {
  const [marcadorPos, setMarcadorPos] = useState<[number, number]>([lat, lng]);

  // Sincronizar marcador con props externas
  useEffect(() => {
    setMarcadorPos([lat, lng]);
  }, [lat, lng]);

  const handleMapClick = useCallback(
    (newLat: number, newLng: number) => {
      if (soloLectura) return;
      setMarcadorPos([newLat, newLng]);
      onUbicacionCambiada(newLat, newLng);
    },
    [soloLectura, onUbicacionCambiada]
  );

  const handleMarkerDrag = useCallback(
    (e: L.LeafletEvent) => {
      const marker = e.target as L.Marker;
      const pos = marker.getLatLng();
      setMarcadorPos([pos.lat, pos.lng]);
      onUbicacionCambiada(pos.lat, pos.lng);
    },
    [onUbicacionCambiada]
  );

  // Memoizar el handler de eventos del marcador
  const dragHandlers = useMemo(
    () => ({
      dragend: handleMarkerDrag,
    }),
    [handleMarkerDrag]
  );

  return (
    <MapContainer
      center={centroInicial}
      zoom={16}
      style={{ width: '100%', height: '100%', minHeight: 220 }}
      zoomControl={true}
      attributionControl={false}
      dragging={!soloLectura}
      scrollWheelZoom={!soloLectura}
      doubleClickZoom={!soloLectura}
      touchZoom={!soloLectura}
    >
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
        url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
      />

      <MapClickHandler onClick={handleMapClick} />
      <MapCenterUpdater centro={centroInicial} />

      <Marker
        position={marcadorPos}
        icon={markerIcon}
        draggable={!soloLectura}
        eventHandlers={soloLectura ? undefined : dragHandlers}
      />
    </MapContainer>
  );
}