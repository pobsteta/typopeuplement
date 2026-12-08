suppressMessages(library(sf)); sf_use_s2(FALSE)
out <- "/home/pascal/dev/typopeuplement/.claude/worktrees/mission-207/inst/extdata/config/leoncel-aoi-plan.gpkg"
onf <- st_make_valid(st_read("/tmp/m207/onf.gpkg", quiet=TRUE)); bdf <- st_make_valid(st_read("/tmp/m207/bdf.gpkg", quiet=TRUE))
d <- onf[onf$llib_frt=="Forêt domaniale de Leoncel",]
pub <- st_union(onf)
ha <- function(g) round(sum(as.numeric(st_area(g)))/1e4,1)
z <- st_union(st_buffer(st_geometry(d), 1000))
ser <- st_make_valid(st_read("https://geodata.inrae.fr/geoserver/inrae/ows?service=WFS&version=2.0.0&request=GetFeature&typeNames=inrae:ser_l93&outputFormat=application/json&srsName=EPSG:2154&bbox=870000,6420000,878000,6434000,EPSG:2154", quiet=TRUE))
h10 <- st_geometry(ser[ser$codeser=="H10",])
z <- st_intersection(z, h10)
foret <- st_union(bdf[grepl("^(FF|FO)", bdf$code_tfv),])
bb <- st_bbox(z); xs <- seq(floor(bb[1]/1000), floor(bb[3]/1000)); ys <- seq(floor(bb[2]/1000)+1, floor(bb[4]/1000)+1)
g <- expand.grid(x=xs,y=ys)
sq <- st_sfc(lapply(seq_len(nrow(g)), function(i) { x <- g$x[i]*1000; y <- g$y[i]*1000
  st_polygon(list(rbind(c(x,y), c(x+1000,y), c(x+1000,y-1000), c(x,y-1000), c(x,y)))) }), crs=2154)
fz <- st_intersection(foret, z)
sel <- sq[lengths(st_intersects(sq, fz))>0]
cat("dalles", length(sel), "\n")
cat("noms", paste(sprintf("%04d-%04d", round(st_bbox(sel)[1]/1000)*0 + sapply(sel, function(s) st_bbox(s)[1]/1000), sapply(sel, function(s) st_bbox(s)[4]/1000)), collapse=" "), "\n")
f <- st_intersection(foret, z)
fpub <- st_intersection(f, pub)
cat("tampon", ha(z), "foret", ha(f), "pub", ha(fpub), "prive", ha(st_difference(f, pub)), "\n")
# SER H10
ser <- try(st_read("https://data.geopf.fr/wfs/ows?service=WFS", quiet=TRUE), silent=TRUE)
# pixels de terrain : prive, a >= 2 pixels (53,2 m) de la domaniale et du public, a >= 2 pixels du bord du polygone
pas <- 26.6
loin <- st_buffer(pub, 2*pas)
pick <- function(codes, lab) {
  p <- bdf[bdf$code_tfv %in% codes,]
  p <- st_intersection(st_geometry(p), z)
  p <- st_difference(p, loin)
  p <- st_buffer(p, -2*pas)
  p <- st_cast(p[!st_is_empty(p)], "POLYGON")
  a <- as.numeric(st_area(p)); p <- p[which.max(a)]
  pt <- st_coordinates(st_point_on_surface(p))
  # centre de pixel d'une grille de 26,6 m (origine 0,0 provisoire, comme 019)
  cx <- (floor(pt[1]/pas)+0.5)*pas; cy <- (floor(pt[2]/pas)+0.5)*pas
  st_sf(role=lab, x2154=round(cx,1), y2154=round(cy,1), geometry=st_sfc(st_point(c(cx,cy)), crs=2154))
}
pts <- rbind(pick("FF1-09-09","FRE franc"), pick(c("FF31","FF32"),"entre FRE et FIR"), pick(c("FO1","FO3"),"hors cle"))
# ce qui designe chaque pixel
inf <- st_join(pts, bdf[,c("code_tfv","tfv","essence")])
w <- st_coordinates(st_transform(pts, 4326)); inf$lon <- round(w[,1],5); inf$lat <- round(w[,2],5)
inf$dist_domaniale_m <- round(as.numeric(st_distance(pts, st_union(st_geometry(d)))),0)
inf$dist_public_m <- round(as.numeric(st_distance(pts, pub)),0)
print(st_drop_geometry(inf))
st_write(data.frame(nom="emprise_leoncel_tampon_1km", surface_ha=ha(z), geometry=z) |> st_as_sf(), out, layer="emprise", delete_dsn=TRUE, quiet=TRUE)
st_write(d[, "llib_frt"], out, layer="foret_domaniale", quiet=TRUE)
st_write(inf, out, layer="pixels_terrain_provisoires", quiet=TRUE)
# carte
png("/tmp/m207/carte.png", 1600, 1400, res=150)
par(mar=c(1,1,3,1))
plot(st_geometry(z), border="black", lwd=2, main="Leoncel : emprise du plan (tampon 1 km) et pixels de terrain provisoires")
plot(st_geometry(f), col="#cfe8c4", border=NA, add=TRUE)
plot(st_geometry(st_intersection(f, pub)), col="#7fb36b", border=NA, add=TRUE)
plot(st_geometry(d), border="#1b5e20", lwd=2, add=TRUE)
plot(st_geometry(z), lwd=2, add=TRUE)
cols <- c("#d32f2f","#f9a825","#1565c0")
plot(st_geometry(inf), pch=19, cex=2.2, col=cols, add=TRUE)
text(st_coordinates(inf)[,1], st_coordinates(inf)[,2], 1:3, pos=3, font=2, cex=1.5)
legend("bottomleft", c("foret privee (BD Foret)","foret publique (ONF)","domaniale de Leoncel","1 FRE franc","2 entre FRE et FIR","3 hors cle"),
  fill=c("#cfe8c4","#7fb36b",NA,NA,NA,NA), border=NA, pch=c(NA,NA,NA,19,19,19), col=c(NA,NA,NA,cols), bty="n", cex=1.1)
legend("topright", paste0("Lambert-93 (EPSG:2154) ; ", ha(z), " ha"), bty="n")
dev.off()
