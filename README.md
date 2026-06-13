# Mobility Knowledge Graph (MKG) - Izmir Metro Live Demo

This MATLAB application simulates and predicts spatiotemporal passenger travel patterns over the 24 stations of the Izmir Metro network. It implements a personalized destination prediction model based on the concept of a **Mobility Knowledge Graph (MKG)**, utilizing a truly joint spatiotemporal Non-negative Matrix Factorization (NMF) with a shared latent matrix $V$ to analyze behavioral patterns.

## Architecture (MVC)

The project is structured under the Model-View-Controller (MVC) paradigm:

*   **`IzmirMetroMKGDemo.m` (Controller):** Entry point of the application. Handles interactive callbacks and binds Model data to View components.
*   **`initializeModelData.m` (Model):** Loads real station names from `metro-istasyonlar.csv`, defines behavior profiles (Commuter, Student, Shopper, etc.), constructs synthetic trip matrices, and computes spatiotemporal factorization components jointly using a shared latent matrix.
*   **`buildDemoUI.m` (View):** Programmatically constructs the interactive layout, sliders, dropdowns, and plotting axes.
*   **`calculateSimulatedPredictions.m`:** Spatiotemporal prediction engine combining user profile attention weights, temporal activations, and spatial latent factors.
*   **`runJointNMF.m`:** Solver for the truly joint optimization of temporal and spatial matrix factorization components using a shared latent matrix and multiplicative update rules.
*   **`drawTripArrow.m`:** Visual helper function that draws directed flow arrows on the network map.
*   **`metro-istasyonlar.csv`:** Data file containing coordinates and names of the Izmir Metro stations.

## How to Run

1. Open MATLAB.
2. Navigate to this directory (or add it to your MATLAB path).
3. Type the following command in the Command Window and press Enter:
   ```matlab
   IzmirMetroMKGDemo
   ```

## Reference Paper

This project is inspired by and replicates the spatiotemporal travel behavior prediction framework presented in:

> Qi Zhang, Zhiyong Ma, Zhenliang Zhang, Erik Jenelius (2025). 
> **"Mobility knowledge graph: review and its application in public transport."** 
> *Transportation*, 52(3), 1119–1145.
> [DOI: 10.1007/s11116-023-10451-8](https://doi.org/10.1007/s11116-023-10451-8)
